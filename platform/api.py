from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
import subprocess
import os
import json
import glob
import time
import uvicorn

app = FastAPI()

SCRIPT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENVS_DIR = os.path.join(SCRIPT_DIR, "envs")
LOGS_DIR = os.path.join(SCRIPT_DIR, "logs")

os.makedirs(ENVS_DIR, exist_ok=True)
os.makedirs(LOGS_DIR, exist_ok=True)

class CreateEnvRequest(BaseModel):
    name: str = "sandbox"
    ttl: int = 1800


class OutageRequest(BaseModel):
    mode: str

VALID_OUTAGE_MODES = {"crash", "pause", "network", "recover", "stress"}


def get_env(env_id: str):
    path = os.path.join(ENVS_DIR, f"{env_id}.json")
    if not os.path.exists(path):
        raise HTTPException(status_code=404, detail="Environment not found")
    with open(path) as f:
        return json.load(f)


@app.post("/envs")
def create_env(req: CreateEnvRequest):
    result = subprocess.run(
        ["bash", f"{SCRIPT_DIR}/platform/create_env.sh", req.name, str(req.ttl)],
        capture_output=True, text=True
    )
    if result.returncode != 0:
        raise HTTPException(status_code=500, detail=result.stderr or result.stdout)
    return {"message": result.stdout}


@app.get("/envs")
def list_envs():
    envs = []
    for f in glob.glob(os.path.join(ENVS_DIR, "*.json")):
        with open(f) as file:
            data = json.load(file)
            expires_at = data["created_at"] + int(data["ttl"])
            data["ttl_remaining"] = max(0, expires_at - int(time.time()))
            envs.append(data)
    return envs


@app.delete("/envs/{env_id}")
def destroy_env(env_id: str):
    get_env(env_id)
    result = subprocess.run(
        ["bash", f"{SCRIPT_DIR}/platform/destroy_env.sh", env_id],
        capture_output=True, text=True
    )
    if result.returncode != 0:
        raise HTTPException(status_code=500, detail=result.stderr or result.stdout)
    return {"message": f"{env_id} destroyed"}


@app.get("/envs/{env_id}/logs")
def get_logs(env_id: str):
    get_env(env_id)
    log_file = os.path.join(LOGS_DIR, env_id, "app.log")
    if not os.path.exists(log_file):
        return {"logs": []}
    with open(log_file) as f:
        lines = f.readlines()
    return {"logs": lines[-100:]}


@app.get("/envs/{env_id}/health")
def get_health(env_id: str):
    get_env(env_id)
    log_file = os.path.join(LOGS_DIR, env_id, "health.log")
    if not os.path.exists(log_file):
        return {"health": []}
    with open(log_file) as f:
        lines = f.readlines()
    return {"health": [json.loads(l) for l in lines[-10:]]}


@app.post("/envs/{env_id}/outage")
def simulate_outage(env_id: str, req: OutageRequest):
    get_env(env_id)
    if req.mode not in VALID_OUTAGE_MODES:
        raise HTTPException(status_code=400, detail="Invalid outage mode")
    result = subprocess.run(
        ["bash", f"{SCRIPT_DIR}/platform/simulate_outage.sh",
         "--env", env_id, "--mode", req.mode],
        capture_output=True, text=True
    )
    if result.returncode != 0:
        raise HTTPException(status_code=500, detail=result.stderr or result.stdout)
    return {"message": result.stdout}


if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)

    