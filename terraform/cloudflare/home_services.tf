# Unified Home Network Services on Cloudflare (DNS + Tunnel + Access)
#
# To expose a new home service at <key>.ryougi.ca:
#   1. Add an entry to local.home_services below.
#   2. Run `make plan` and `make apply` in terraform/cloudflare/.
# Terraform will automatically create the DNS CNAME, Tunnel ingress rule,
# Cloudflare Access application, and Access policy.

locals {
  home_tunnel_id    = "59c0e2b5-9ad1-4c29-86cf-9d3d175b5755"
  home_tunnel_cname = "${local.home_tunnel_id}.cfargotunnel.com"

  home_services = {
    plex = {
      name          = "Plex"
      service       = "http://192.168.2.15:32400"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "admin"
      policy_name   = "Admins"
      manage_dns    = true
      manage_access = true
    }
    overseerr = {
      name          = "Overseerr"
      service       = "https://overseerr.home.ryougi.ca"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "admin"
      policy_name   = "Admins"
      manage_dns    = true
      manage_access = true
    }
    seerr = {
      name          = "Seerr"
      service       = "https://seerr.home.ryougi.ca"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "admin"
      policy_name   = "Admins"
      manage_dns    = true
      manage_access = true
    }
    jellyfin = {
      name          = "Jellyfin"
      service       = "https://jellyfin.home.ryougi.ca"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "admin"
      policy_name   = "Admins"
      manage_dns    = true
      manage_access = true
    }
    uptime = {
      name          = "Uptime"
      service       = "https://uptime.home.ryougi.ca"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "bypass"
      policy_name   = "All"
      manage_dns    = true
      manage_access = true
    }
    dashy = {
      name          = "Dashy"
      service       = "https://dashy.home.ryougi.ca"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "admin"
      policy_name   = "Admins"
      manage_dns    = true
      manage_access = true
    }
    pve = {
      name          = "PVE"
      service       = "https://pve.home.ryougi.ca:8006"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "admin"
      policy_name   = "Admins"
      manage_dns    = true
      manage_access = true
    }
    tavern = {
      name          = "Tavern"
      service       = "https://tavern.home.ryougi.ca"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "admin"
      policy_name   = "Admins"
      manage_dns    = true
      manage_access = true
    }
    st = {
      name          = "Tavern-K"
      service       = "https://st.home.ryougi.ca"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "admin"
      policy_name   = "Admin"
      manage_dns    = true
      manage_access = true
    }
    box = {
      name          = "Box"
      service       = "ssh://192.168.1.200"
      type          = "ssh"
      no_tls_verify = false
      access        = "admin"
      policy_name   = "admin"
      manage_dns    = true
      manage_access = true
    }
    ha = {
      name          = "home-assistant"
      service       = "https://ha.home.ryougi.ca"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "admin"
      policy_name   = "admin"
      manage_dns    = true
      manage_access = true
    }
    kube = {
      name          = "kubernetes"
      service       = "tcp://192.168.16.20:6443"
      type          = "self_hosted"
      no_tls_verify = true
      access        = "none"
      policy_name   = ""
      manage_dns    = true
      manage_access = false
    }
    simbru = {
      name          = "simbru"
      service       = "https://simbru.home.ryougi.ca"
      type          = "self_hosted"
      no_tls_verify = true
      access        = "none"
      policy_name   = ""
      manage_dns    = true
      manage_access = false
    }
    nas = {
      name          = "Nas"
      service       = "http://192.168.1.21:80"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "none"
      policy_name   = ""
      manage_dns    = true
      manage_access = false
    }
    registry = {
      name          = "Registry"
      service       = "https://registry.home.ryougi.ca"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "none"
      policy_name   = ""
      manage_dns    = true
      manage_access = false
    }
    auth = {
      name          = "Authentik"
      service       = "https://auth.home.ryougi.ca"
      type          = "self_hosted"
      no_tls_verify = false
      access        = "none"
      policy_name   = ""
      manage_dns    = true
      manage_access = false
    }
  }
}

# ---------------------------------------------------------------------------
# Cloudflare Access Groups
# ---------------------------------------------------------------------------

resource "cloudflare_zero_trust_access_group" "admin" {
  account_id = var.account_id
  name       = "Admin"

  include {
    email = [
      "kumori@ryougi.ca",
      "kumori@ryougi.com",
      "bruna@ryougi.com",
    ]
  }
}

# ---------------------------------------------------------------------------
# DNS Records (<service>.ryougi.ca -> Home Tunnel)
# ---------------------------------------------------------------------------

resource "cloudflare_record" "home_service" {
  for_each = { for k, v in local.home_services : k => v if v.manage_dns }

  zone_id = data.cloudflare_zone.ryougi.id
  name    = each.key
  content = local.home_tunnel_cname
  type    = "CNAME"
  proxied = true
}

# ---------------------------------------------------------------------------
# Active Home Tunnel Configuration (tunnel "Test")
# ---------------------------------------------------------------------------

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "home" {
  account_id = var.account_id
  tunnel_id  = local.home_tunnel_id

  config {
    warp_routing {
      enabled = true
    }

    ingress_rule {
      hostname = "test.ryougi.ca"
      service  = "http://localhost:80"
      origin_request {
        access {
          required  = true
          team_name = "ryougi"
          aud_tag   = ["99f24cfbe296741d2df8d641d6b46aea8b012f035efe7215a18e7826cfce004f"]
        }
      }
    }

    ingress_rule {
      hostname = "pfsense.ryougi.ca"
      service  = "https://pfsense.home.ryougi.ca"
      origin_request {
        no_tls_verify = false
        access {
          required  = true
          team_name = "ryougi"
          aud_tag   = ["99f24cfbe296741d2df8d641d6b46aea8b012f035efe7215a18e7826cfce004f"]
        }
      }
    }

    ingress_rule {
      hostname = "ryougi.ca"
      service  = "http://192.168.2.16:80"
    }

    ingress_rule {
      hostname = "ha.ryougi.ca"
      path     = "api/webhook"
      service  = "https://ha.home.ryougi.ca"
    }

    ingress_rule {
      hostname = "dev.bayoudb.com"
      service  = "https://crocodile-ui.home.ryougi.ca"
    }

    ingress_rule {
      hostname = "wrbgc.ca"
      service  = "https://wrbgc.home.ryougi.ca"
    }

    ingress_rule {
      hostname = "dev.wrbgc.ca"
      service  = "https://dev.wrbgc.home.ryougi.ca"
    }

    dynamic "ingress_rule" {
      for_each = local.home_services
      content {
        hostname = "${ingress_rule.key}.ryougi.ca"
        service  = ingress_rule.value.service
        dynamic "origin_request" {
          for_each = ingress_rule.value.no_tls_verify ? [1] : []
          content {
            no_tls_verify = true
          }
        }
      }
    }

    ingress_rule {
      service = "http_status:404"
    }
  }
}

# ---------------------------------------------------------------------------
# Cloudflare Access Applications & Policies
# ---------------------------------------------------------------------------

resource "cloudflare_zero_trust_access_application" "home_service" {
  for_each = { for k, v in local.home_services : k => v if v.manage_access }

  account_id                = var.account_id
  name                      = each.value.name
  domain                    = "${each.key}.ryougi.ca"
  type                      = each.value.type
  session_duration           = "24h"
  app_launcher_visible       = true
  auto_redirect_to_identity  = false
  http_only_cookie_attribute = true
}

resource "cloudflare_zero_trust_access_policy" "home_service" {
  for_each = { for k, v in local.home_services : k => v if v.manage_access && v.access != "none" }

  account_id     = var.account_id
  application_id = cloudflare_zero_trust_access_application.home_service[each.key].id
  name           = each.value.policy_name
  precedence     = 1
  decision       = each.value.access == "bypass" ? "bypass" : "allow"

  include {
    group                   = each.value.access == "admin" ? [cloudflare_zero_trust_access_group.admin.id] : null
    everyone                = each.value.access == "bypass" ? true : null
    email_domain            = each.value.access == "ryougi_domain" ? ["ryougi.com"] : null
    any_valid_service_token = each.value.access == "ryougi_domain" ? true : null
  }
}
