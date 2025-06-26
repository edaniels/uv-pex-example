# External Script

To run:
```bash
just build-wheel bar
python3 -m venv .venv
source .venv/bin/activate
pip3 install --find-links=file://`pwd`/../wheelhouse -r requirements.txt
python3 main.py
```
