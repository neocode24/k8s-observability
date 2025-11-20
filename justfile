# OrbStack K3S Observability Stack
# Just task runner for Kubernetes deployment

# 기본 변수
namespace := "observability"

# 전체 Stack 배포
deploy:
    kubectl apply -k k8s/
    @echo "Waiting for pods to be ready..."
    kubectl wait --for=condition=ready pod -l app=loki -n {{namespace}} --timeout=60s || true
    kubectl wait --for=condition=ready pod -l app=prometheus -n {{namespace}} --timeout=60s || true
    kubectl wait --for=condition=ready pod -l app=jaeger -n {{namespace}} --timeout=60s || true
    kubectl wait --for=condition=ready pod -l app=otel-collector -n {{namespace}} --timeout=60s || true
    kubectl wait --for=condition=ready pod -l app=grafana -n {{namespace}} --timeout=60s || true
    @just info

# Stack 삭제
delete:
    kubectl delete -k k8s/

# Pod/Service 상태 확인
status:
    @echo "=== Pods ==="
    kubectl get pods -n {{namespace}}
    @echo "\n=== Services ==="
    kubectl get svc -n {{namespace}}

# 접속 정보 출력
info:
    @echo "\n=== Observability Stack Access ==="
    @echo "Grafana:        http://localhost:30300 (admin/admin)"
    @echo "Jaeger UI:      http://localhost:30686"
    @echo "OTEL Collector: http://localhost:30318"

# 로그 확인 (예: just logs grafana)
logs service:
    kubectl logs -n {{namespace}} -l app={{service}} --tail=100 -f

# Port forward (예: just port-forward prometheus 9090)
port-forward service port:
    kubectl port-forward -n {{namespace}} service/{{service}} {{port}}:{{port}}

# 기본 명령어 목록 출력
default:
    @just --list
