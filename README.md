# K8S Observability Stack

OrbStack K3S 환경을 위한 경량 관찰성 스택 (Loki + Prometheus + Jaeger + OTEL Collector + Grafana)

## Stack 구성

| 컴포넌트 | 역할 | 포트 | Storage |
|---------|------|------|---------|
| **Loki** | 로그 저장 | 3100 | emptyDir (3일) |
| **Prometheus** | 메트릭 저장 | 9090 | emptyDir (7일) |
| **Jaeger** | 분산 추적 | 16686 (UI), 14250 (gRPC) | in-memory |
| **OTEL Collector** | 통합 수집 | 4318 (OTLP), 8889 (Prometheus) | - |
| **Grafana** | 시각화 | 3000 | - |

## Quick Start

### Just 설치
```bash
# macOS
brew install just

# Linux
curl --proto '=https' --tlsv1.2 -sSf https://just.systems/install.sh | bash

# 기타: https://github.com/casey/just#installation
```

### 배포 및 관리
```bash
# 전체 Stack 배포 (Pod 대기 + 접속 정보 출력)
just deploy

# Stack 삭제
just delete

# Pod/Service 상태 확인
just status

# 접속 정보 출력
just info

# 로그 확인 (예: Grafana 로그)
just logs grafana

# Port forward (예: Prometheus)
just port-forward prometheus 9090

# 사용 가능한 명령어 목록
just --list
```

### Kustomize 직접 사용
```bash
# 배포
kubectl apply -k k8s/

# 삭제
kubectl delete -k k8s/

# 상태 확인
kubectl get pods,svc -n observability
```

### 접속 정보
```bash
# Grafana (시각화)
http://localhost:30300
# 초기 로그인: admin / admin

# Jaeger UI (Trace)
http://localhost:30686

# OTEL Collector (OTLP endpoint)
http://localhost:30318
```

## A2A-Edge 연동

### 환경변수 설정
```bash
# Local 개발
export ENABLE_OTEL=true
export OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:30318

# K8S 배포 (a2a-edge ConfigMap)
ENABLE_OTEL: "true"
OTEL_EXPORTER_OTLP_ENDPOINT: "http://otel-collector.observability:4318"
```

### Grafana 대시보드

**Loki (로그 쿼리)**:
```logql
{service_name="a2a-edge"} |= "POST /a2a"
```

**Prometheus (메트릭 쿼리)**:
```promql
# HTTP 요청 수
rate(http_server_duration_count[5m])

# P95 레이턴시
histogram_quantile(0.95, rate(http_server_duration_bucket[5m]))
```

**Jaeger (Trace 검색)**:
- Service: `a2a-edge`
- Operation: `POST /a2a`, `task.create`, `task.run`

## Storage 전략

### emptyDir 사용 (OrbStack 로컬 환경)
- **장점**: 설정 간단, 디스크 절약, 빠른 반복 개발
- **단점**: Pod 재시작 시 데이터 손실

### Retention 정책
- **Loki**: 3일 (로그는 디버깅 목적)
- **Prometheus**: 7일 (메트릭은 단기 트렌드)
- **Jaeger**: in-memory (Trace는 실시간 분석)

### Production 환경
Production 배포 시 PVC 사용 권장:
```yaml
# loki/statefulset.yaml
volumeClaimTemplates:
  - metadata:
      name: loki-storage
    spec:
      accessModes: ["ReadWriteOnce"]
      resources:
        requests:
          storage: 10Gi
```

## 리소스 사용량 (OrbStack)

| 컴포넌트 | Memory | CPU |
|---------|--------|-----|
| Loki | 256Mi | 0.1 |
| Prometheus | 512Mi | 0.2 |
| Jaeger | 512Mi | 0.2 |
| OTEL Collector | 256Mi | 0.1 |
| Grafana | 256Mi | 0.1 |
| **Total** | **~2GB** | **0.7** |

## 문제 해결

### Pod가 CrashLoopBackOff
```bash
# 로그 확인
kubectl logs -n observability <pod-name>

# 이벤트 확인
kubectl describe pod -n observability <pod-name>
```

### Grafana에서 Datasource 연결 실패
```bash
# Service DNS 확인
kubectl exec -n observability <grafana-pod> -- nslookup loki

# Service Endpoint 확인
kubectl get endpoints -n observability
```

### OTEL Collector로 데이터 안 들어옴
```bash
# OTEL Collector 로그 확인
kubectl logs -n observability -l app=otel-collector

# a2a-edge에서 연결 테스트
curl http://otel-collector.observability:4318/v1/traces
```

## Architecture

```
A2A-Edge (a2a-dev namespace)
    ↓ OTLP (http://otel-collector.observability:4318)
OTEL Collector (observability namespace)
    ├─ Traces → Jaeger:14250
    ├─ Logs → Loki:3100
    └─ Metrics → Prometheus endpoint :8889
              ↓ scrape
          Prometheus
              ↓
          Grafana (통합 시각화)
```

## Related Projects

- **A2A-Edge**: ../a2a-edge/ (별도 Git repo)
- **Grafana Loki**: https://grafana.com/oss/loki/
- **Prometheus**: https://prometheus.io/
- **Jaeger**: https://www.jaegertracing.io/
- **OpenTelemetry**: https://opentelemetry.io/
