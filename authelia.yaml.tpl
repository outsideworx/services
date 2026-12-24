access_control:
  default_policy: one_factor
authentication_backend:
  file:
    path: /config/users.yaml
  password_reset:
    disable: true
identity_providers:
  oidc:
    clients:
      - authorization_policy: one_factor
        consent_mode: implicit
        id: grafana
        redirect_uris:
          - https://grafana.outsideworx.net/login/generic_oauth
        scopes:
          - email
          - groups
          - openid
          - profile
        secret: "${AUTHELIA_OIDC_GRAFANA_HASH}"
      - authorization_policy: one_factor
        consent_mode: implicit
        id: immich
        redirect_uris:
          - https://immich.outsideworx.net/auth/login
          - https://immich.outsideworx.net/user-settings
          - app.immich:///oauth-callback
        scopes:
          - email
          - openid
          - profile
        secret: "${AUTHELIA_OIDC_IMMICH_HASH}"
      - authorization_policy: one_factor
        consent_mode: implicit
        id: services
        redirect_uris:
          - https://services.outsideworx.net/login/oauth2/code/authelia
        scopes:
          - email
          - groups
          - openid
          - profile
        secret: "${AUTHELIA_OIDC_SERVICES_HASH}"
      - authorization_policy: one_factor
        consent_mode: implicit
        id: wg-easy
        redirect_uris:
          - https://vpn.outsideworx.net/api/auth/oidc/callback
          - https://vpn.outsideworx.net/api/auth/oidc/link
        scopes:
          - email
          - openid
          - profile
        secret: "${AUTHELIA_OIDC_WG_EASY_HASH}"
notifier:
  filesystem:
    filename: /tmp/authelia-notifier.txt
server:
  asset_path: /config/assets
  port: 80
session:
  domain: outsideworx.net
storage:
  local:
    path: /tmp/authelia-storage.db
telemetry:
  metrics:
    address: tcp://0.0.0.0:81
    enabled: true
theme: auto
