set positional-arguments := true
set unstable := true
set allow-duplicate-variables := true

os_arch := os() + '_' + arch()
build_dir := absolute_path('build' / os_arch)
dist_dir := absolute_path('dist' / os_arch)
python-version := shell('cat .python-version')
docker_platform := env('DOCKER_PLATFORM', "linux" / arch())

default:
    @just -l

[private]
_ := require('yq')
[private]
_ := require('actionlint')
[private]
_ := require('uv')
[private]
_ := require('uvx')

lint:
    uvx ruff@latest check --fix
    uvx yamllint .
    actionlint

format:
    just --fmt
    uvx ruff@latest format

run target module:
    uv run --all-extras --exact --isolated --package $(cat {{ target }}/pyproject.toml | yq -p toml ".project.name") -m {{ module }}

build-all-wheels platform='native':
    cat pyproject.toml | yq -p toml ".tool.uv.workspace.members.[]" | xargs -t -I {} $(which bash) -c 'just build-wheel {} {{ platform }} || exit 255'

check-all-imports:
    cat pyproject.toml | yq -p toml ".tool.uv.workspace.members.[]" | xargs -t -I {} $(which bash) -c 'just check-imports {} || exit 255'

check-imports target:
    @# This:
    @# 1. runs with all dependencies possibly needed by the package.
    @# 2. runs basedpyright utilizing the .venv (temporary) we just synchronized
    @# 3. looks for missing imports with reportMissingImports
    @# 4. verifies there are 0 instances of reportMissingImports.
    @uv sync --all-extras --exact --package $(cat {{ target }}/pyproject.toml | yq -p toml ".project.name") 
    @# Verify we have basedpyright
    @uv run --all-extras --exact --isolated --package $(cat {{ target }}/pyproject.toml | yq -p toml ".project.name") basedpyright --version
    uv run --all-extras --exact --isolated --package $(cat {{ target }}/pyproject.toml | yq -p toml ".project.name") basedpyright {{ target }} \
      | grep reportMissingImports | tee /dev/stderr | wc -l | xargs -I {} [ {} -eq "0" ]

write-requirements target:
    @mkdir -p {{ build_dir }}
    @uv pip compile {{ target }}/pyproject.toml -o {{ build_dir }}/{{ target }}-requirements.txt --universal
    @echo "-e file://{{ absolute_path(target) }}" >> {{ build_dir }}/{{ target }}-requirements.txt

build-wheel target platform='native':
    just check-imports {{ target }}
    just build-wheel-{{ platform }} {{ target }}

build-wheel-native target:
    @echo 'Building wheel for {{ target }} for {{ os_arch }}'
    just check-imports {{ target }}
    just write-requirements {{ target }}
    uvx -p {{ python-version }} pip wheel -r {{ build_dir }}/{{ target }}-requirements.txt -w wheelhouse

build-wheel-docker target:
    @echo 'Building wheel for {{ target }} on docker'
    docker run --platform {{ docker_platform }} --rm -v `pwd`:/io ghcr.io/astral-sh/uv:debian /io/etc/just-run-on-linux.sh just build-wheel {{ target }}

run-pex target module bundle-python='no':
    just build-pex {{ target }} {{ module }} native {{ bundle-python }}
    @if [ '{{ bundle-python }}' != 'no' ]; then {{ dist_dir }}/{{ module }}; else {{ dist_dir }}/{{ module }}.pex; fi

build-uvicorn-pex target module platform='native' bundle-python='no':
    @just build-pex-bundle-{{ bundle-python }} {{ target }} {{ module }} "'uvicorn[standard]' -c uvicorn --inject-args '{{ module }}'" {{ platform }}

build-pex target module platform='native' bundle-python='no':
    @just build-pex-bundle-{{ bundle-python }} {{ target }} {{ module }} '-m {{ module }}' {{ platform }}

build-pex-bundle-no target module module_args platform='native':
    @just build-pex-{{ platform }} {{ target }} {{ module }} "{{ module_args }}" "no" ""

build-pex-bundle-eager target module module_args platform='native':
    @just build-pex-{{ platform }} {{ target }} {{ module }} "{{ module_args }}" "eager" "--scie eager"

build-pex-bundle-lazy target module module_args platform='native':
    @just build-pex-{{ platform }} {{ target }} {{ module }} "{{ module_args }}" "lazy" "--scie lazy"

build-pex-native target module module_args bundle-python bundle-arg:
    @echo 'Building pex for {{ target }} -m {{ module }} for {{ os_arch }} (bundle-python={{ bundle-python }})'
    just check-imports {{ target }}
    just write-requirements {{ target }}
    @rm -rf {{ dist_dir }}/{{ module }}.pex || true
    @rm -rf {{ dist_dir }}/{{ module }} || true
    @mkdir -p {{ dist_dir }}
    @uvx -p {{ python-version }} pex {{ module_args }} -r {{ build_dir }}/{{ target }}-requirements.txt -o {{ dist_dir }}/{{ module }}.pex  {{ bundle-arg }}
    @if [ '{{ bundle-python }}' != 'no' ]; then echo 'Built bundled pex {{ dist_dir }}/{{ module }}'; fi
    @echo 'Built pex {{ dist_dir }}/{{ module }}.pex'

build-pex-docker target module module_args bundle-python bundle-arg:
    @echo 'Building pex for {{ target }} {{ module }} on docker (bundle-python={{ bundle-python }})'
    docker run --platform {{ docker_platform }} --rm -v `pwd`:/io ghcr.io/astral-sh/uv:debian /io/etc/just-run-on-linux.sh just build-pex-native {{ target }} {{ module }} "{{ module_args }}" {{ bundle-python }} "{{ bundle-arg }}"
    @if [ '{{ bundle-python }}' != 'no' ]; then echo '--Built bundled pex {{ dist_dir }}/{{ module }}'; fi
    @echo '--Built pex {{ dist_dir }}/{{ module }}.pex'
