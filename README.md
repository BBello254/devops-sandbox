# DevOps Sandbox Platform

A lightweight self-service sandbox platform that allows users to create isolated temporary environments, monitor health, simulate outages, and automatically clean up expired environments.

Built with Docker, Docker Compose, Nginx, Bash, Python (FastAPI), and Flask.

## Architecture Diagram

```text
                    +-------------------+
                    |      Client       |
                    +---------+---------+
                              |
                              v
                    +-------------------+
                    |   Nginx Reverse   |
                    |      Proxy        |
                    +---------+---------+
                              |
          +-------------------+-------------------+
          |                                       |
          v                                       v
+-------------------+                 +-------------------+
| Sandbox Env A     |                 | Sandbox Env B     |
| Flask App         |                 | Flask App         |
| Docker Container  |                 | Docker Container  |
+-------------------+                 +-------------------+

        +--------------------------------------+
        | FastAPI Control API                  |
        | create / destroy / logs / outage     |
        +--------------------------------------+

        +--------------------------------------+
        | Cleanup Daemon                       |
        | Auto destroys expired environments   |
        +--------------------------------------+

        +--------------------------------------+
        | Health Monitor                       |
        | Polls /health every 30 seconds       |
        +--------------------------------------+
```

## Prerequisites

- Docker
- Docker Compose
- Python 3
- pip3

## Quick Start

```bash
git clone <your-repo-url>
cd devops-sandbox
make up
make create
curl http://localhost:8000/envs
```
## Network Approach

Each sandbox environment gets:

- A dedicated Docker network
- An isolated Flask application container
- A dynamic Nginx routing configuration

When a new environment is created:

1. A Docker network is created for the environment
2. The application container joins the network
3. The Nginx container connects to the same network
4. A new Nginx config is generated dynamically
5. Nginx reloads automatically

Routing format:

```text
http://env-xxxx.localhost
```

This allows multiple isolated environments to run simultaneously behind a single Nginx reverse proxy.

## Demo Walkthrough

### Start the platform
```make up```

### Create a sandbox enviroment
```make create```

### View active enviroments
```curl http://localhost:8000/envs```
### check enviroment health
```make health```

### Simulate an outage
```make simulate ENV=<env-id> MODE=crash```

### Recover the environment
```make simulate ENV=<env-id> MODE=```recover```

### View application logs
```make logs ENV=<env-id>```

### Destroy the environment manually
```make destroy ENV=<env-id>```

### Verify cleanup and active environments
```curl http://localhost:8000/envs```
## API Endpoints

| Method | Endpoint | Description |
|--------|-----------|-------------|
| POST | `/envs` | Create environment |
| GET | `/envs` | List active environments |
| DELETE | `/envs/{id}` | Destroy environment |
| GET | `/envs/{id}/logs` | Get last 100 app logs |
| GET | `/envs/{id}/health` | Get last 10 health checks |
| POST | `/envs/{id}/outage` | Trigger outage simulation |

## Known Limitations

- Runs on a single Linux VM
- Nginx routing uses localhost subdomains
- Log shipping uses Approach A (simple)
- No HTTPS support