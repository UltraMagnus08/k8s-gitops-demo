terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.25"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.12"
    }
  }
}

provider "kubernetes" {
  config_path = "~/.kube/config"
}

provider "helm" {
  kubernetes {
    config_path = "~/.kube/config"
  }
}

resource "kubernetes_namespace" "dev" {
  metadata {
    name = "app-dev"
    labels = { environment = "development", managed-by = "terraform" }
  }
}

resource "kubernetes_namespace" "prod" {
  metadata {
    name = "app-prod"
    labels = { environment = "production", managed-by = "terraform" }
  }
}

resource "kubernetes_namespace" "monitoring" {
  metadata {
    name = "monitoring"
    labels = { managed-by = "terraform" }
  }
}

# Разворачиваем Prometheus + Grafana через Helm (оптимизировано под 2 ГБ RAM на ноду)
resource "helm_release" "monitoring_stack" {
  name       = "monitoring"
  repository = join("", ["https://", "prometheus-community", ".github.io/", "helm-charts"])

  chart      = "kube-prometheus-stack"
  version    = "65.1.1"
  namespace  = kubernetes_namespace.monitoring.metadata[0].name
  timeout    = 600

  # Пробрасываем Grafana наружу на порт 30080, чтобы открыть в браузере Windows
  set {
    name  = "grafana.service.type"
    value = "NodePort"
  }
  set {
    name  = "grafana.service.nodePort"
    value = "30080"
  }
  # Задаем простой пароль администратора для входа в Grafana
  set {
    name  = "grafana.adminPassword"
    value = "admin123"
  }
  # Отключаем Alertmanager, чтобы сэкономить ~150 МБ RAM
  set {
    name  = "alertmanager.enabled"
    value = "false"
  }
  # Ставим жесткий потолок памяти для Prometheus (не больше 400 МБ)
  set {
    name  = "prometheus.prometheusSpec.resources.limits.memory"
    value = "400Mi"
  }
  set {
    name  = "prometheus.prometheusSpec.resources.requests.memory"
    value = "200Mi"
  }
}

resource "kubernetes_namespace" "argocd" {
  metadata {
    name = "argocd"
  }
}

resource "helm_release" "argocd" {
  name       = "argocd"
  repository = join("", ["https://", "argoproj", ".github.io/", "argo-helm"])
  chart      = "argo-cd"
  version    = "7.7.10"
  namespace  = kubernetes_namespace.argocd.metadata[0].name
  timeout    = 600

  set {
    name  = "server.service.type"
    value = "NodePort"
  }
  set {
    name  = "server.service.nodePortHttp"
    value = "30070"
  }
  # Отключаем лишний HTTPS внутри пода, чтобы открывать по обычному http:// без ошибок сертификата
  set {
    name  = "configs.params.server\\.insecure"
    value = "true"
  }
}
