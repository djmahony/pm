# Scripts

Bash scripts for Mac, Linux and Windows (Windows: run from Git Bash).

- `start.sh` - builds the `pm-app` Docker image and runs it on http://localhost:8000 with `.env` and the `pm-data` volume mounted at `/app/data`
- `stop.sh` - stops and removes the `pm-app` container (the `pm-data` volume is kept)
