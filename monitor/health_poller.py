import os
import json
import time
import requests
from datetime import datetime

SCRIPT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ENVS_DIR = os.path.join(SCRIPT_DIR, "envs")
LOGS_DIR = os.path.join(SCRIPT_DIR, "logs")

os.makedirs(ENVS_DIR, exist_ok=True)
os.makedirs(LOGS_DIR, exist_ok=True)

def get_active_envs():
    envs = []
    for f in os.listdir(ENVS_DIR):
        if f.endswith(".json"):
            with open(os.path.join(ENVS_DIR, f)) as file:
                envs.append(json.load(file))
    return envs

def check_health(env):
    env_id = env["id"]
    url = f"http://{env_id}.localhost/health"
    log_file = os.path.join(LOGS_DIR, env_id, "health.log")
    os.makedirs(os.path.dirname(log_file), exist_ok=True)

    try:
        start = time.time()
        response = requests.get(url, timeout=5)
        latency = round((time.time() - start) * 1000, 2)
        status = response.status_code
    except Exception:
        status = 0
        latency = 0

    entry = {
        "timestamp": datetime.now().isoformat(),
        "status": status,
        "latency_ms": latency
    }

    with open(log_file, "a") as f:
        f.write(json.dumps(entry) + "\n")

    return status

def run():
    failure_counts = {}

    while True:
        envs = get_active_envs()
        for env in envs:
            env_id = env["id"]
            status = check_health(env)

            if status != 200:
                failure_counts[env_id] = failure_counts.get(env_id, 0) + 1
                if failure_counts[env_id] >= 3:
                    print(f"WARNING: {env_id} is degraded!")
                    env["status"] = "degraded"
                    state_file = os.path.join(ENVS_DIR, f"{env_id}.json")
                    with open(state_file, "w") as f:
                        json.dump(env, f, indent=2)
            else:
                failure_counts[env_id] = 0

        time.sleep(30)

if __name__ == "__main__":
    run()

