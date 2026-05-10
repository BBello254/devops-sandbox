-include .env
export

up:
	mkdir -p logs envs nginx/conf.d
	docker compose up -d
	nohup bash platform/cleanup_daemon.sh > logs/cleanup_daemon.out 2>&1 &
	nohup python3 monitor/health_monitor.py > logs/health_monitor.log 2>&1 &
	nohup python3 platform/api.py > logs/api.log 2>&1 &

down:
	pkill -f "platform/api.py" || true
	pkill -f "platform/cleanup_daemon.sh" || true
	pkill -f "monitor/health_monitor.py" || true
	docker compose down
	docker ps -q --filter "label=sandbox.env" | xargs -r docker stop
	docker ps -aq --filter "label=sandbox.env" | xargs -r docker rm

create:
	@read -p "Enter environment name: " name; \
	read -p "Enter TTL in seconds (default 1800): " ttl; \
	bash platform/create_env.sh $$name $${ttl:-1800}

destroy:
	bash platform/destroy_env.sh $(ENV)

logs:
	tail -f logs/$(ENV)/app.log

health:
	cat logs/*/health.log 2>/dev/null || echo "No health logs yet"

simulate:
	bash platform/simulate_outage.sh --env $(ENV) --mode $(MODE)

clean:
	rm -rf logs/* envs/* nginx/conf.d/*
	docker ps -aq --filter "label=sandbox.env" | xargs -r docker rm -f

.PHONY: up down create destroy logs health simulate clean