.PHONY: deploy delete logs port-forward status

# 전체 Stack 배포
deploy:
	kubectl apply -k k8s/
	@echo "Waiting for pods to be ready..."
	kubectl wait --for=condition=ready pod -l app=loki -n observability --timeout=60s || true
	kubectl wait --for=condition=ready pod -l app=prometheus -n observability --timeout=60s || true
	kubectl wait --for=condition=ready pod -l app=jaeger -n observability --timeout=60s || true
	kubectl wait --for=condition=ready pod -l app=otel-collector -n observability --timeout=60s || true
	kubectl wait --for=condition=ready pod -l app=grafana -n observability --timeout=60s || true
	@echo "\n=== Observability Stack Deployed ==="
	@echo "Grafana: http://localhost:30300 (admin/admin)"
	@echo "Jaeger: http://localhost:30686"
	@echo "OTEL Collector: http://localhost:30318"

# Stack 삭제
delete:
	kubectl delete -k k8s/

# Pod 상태 확인
status:
	kubectl get pods -n observability
	kubectl get svc -n observability

# 로그 확인 (예: make logs SERVICE=grafana)
logs:
	kubectl logs -n observability -l app=$(SERVICE) --tail=100 -f

# Port forward (예: make port-forward SERVICE=prometheus PORT=9090)
port-forward:
	kubectl port-forward -n observability service/$(SERVICE) $(PORT):$(PORT)

# Grafana 접속
grafana:
	@echo "Opening Grafana..."
	open http://localhost:30300

# Jaeger 접속
jaeger:
	@echo "Opening Jaeger..."
	open http://localhost:30686
