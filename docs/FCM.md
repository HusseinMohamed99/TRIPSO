# FCM push — payload contract + console steps

Code: `lib/shared/services/push_service.dart`. Sending is done by
Hussein from the Firebase console (no server needed for topic sends).

## Topics (per locale, subscribed only after in-context permission)

- `tripso_update_ar` / `tripso_update_en` — new version available
- `tripso_maintenance_ar` / `tripso_maintenance_en` — maintenance notices
- `tripso_occasion_ar` / `tripso_occasion_en` — occasions (Ramadan/Eid…)

## Payload

Notification title/body in the topic's language, plus data:

```json
{
  "link": "tripso://city/Cairo",
  "kind": "update"
}
```

`link` variants: `tripso://city/<cityId>`,
`tripso://place/<cityId>/<placeId>`, `tripso://plans`,
`tripso://passport`. `kind`: `update|maintenance|occasion|plan|info`.
Tap opens that screen (foreground, background, terminated). Invalid
links are ignored safely.

## Console steps

1. Firebase console → project `tripso-ac883` → Cloud Messaging →
   enable if prompted.
2. Send test message to your own device token first (token is not
   shown in-app; use a debug build log or topic test with only your
   phone subscribed).
3. For a real send: Messaging → Create campaign → target Topic
   (e.g. `tripso_update_ar`), set title/body, add custom data
   `link` + `kind` under "Additional options".
4. iOS: upload APNs auth key (Apple Developer → Keys) in
   Project settings → Cloud Messaging before iOS push can work.
5. Never send personal data in title/body/data.
