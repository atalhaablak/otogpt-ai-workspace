# App map (demo app review)

Source: a hands-on review of the OtoGPT demo app on **iOS, version 10.3.1, with a B2B (Kurumsal) demo account**.
Only observed behaviour is listed. B2C and station flows were **not** reviewed.
UI labels are in Turkish as shown in the app; see the glossary in [`AGENTS.md`](../AGENTS.md#4-glossary).

## 1. Navigation structure

| Area | Entry | What it shows |
|---|---|---|
| **Ana Sayfa** (tab) | Bottom tab 1 | Greeting, assigned vehicle (plate · model), service-entitlement card (e.g. remaining washes 100/100, "Tüm haklarım"), service switcher. Top right: **OtoGPT Asistan** (robot) and **notifications** (bell) |
| **Araçlarım** (tab) | Bottom tab 2 | Plate, model, Kilometre ("Kayıtlı değil"), Şasi No, Araç sınıfı. Note: data comes from the fleet, report errors to the fleet manager. "Lastik Durumu: Yakında" |
| **QR Kod** (tab) | Bottom tab 3 (centre) | Generates a QR code to receive a service at a station |
| **Harita** (tab) | Bottom tab 4 | Map with search, filters Tümü / Yıkama / Lastik / Bakım, my-location button |
| **Profil** (tab) | Bottom tab 5 | Name, plate, "Kurumsal Üyelik", verified contact info (masked), plus the entries below |
| Profil → Randevularım | List | Appointments. Empty state → "İstasyon bul" |
| Profil → Geçmiş İşlemler | List | Past transactions (empty in demo) |
| Profil → Bildirimler | Settings | Notification settings matrix (see F6) |
| Profil → Fırsatlar | List | Kampanyalar / Duyurular |
| Profil → Hediye Kodum Var | Form | Redeems a gift code, which adds a new entitlement |
| Profil → Yardım & Destek | Help | FAQ search, WhatsApp support |
| Profil → Hakkında | Info | App version |
| Bell (top right) | Inbox | Notification inbox + settings |
| Robot (top right) | Chat | OtoGPT Asistan with vehicle context and suggested questions |

## 2. Home service switcher states (B2B demo account)

| Service | State for this account | What the user can do |
|---|---|---|
| **Yıkama** | Entitlement defined (e.g. 100/100) | Nearby stations → detail → Hemen Git / Randevu Al |
| **Lastik** | "Your entitlement is not defined, ask your fleet manager" | Nothing. Dead end |
| **Bakım** | Same message. Lists Periyodik bakım, Yağ ve filtre, Klima bakımı, Arıza tespiti | Tapping a service opens a sheet with only "Tamam" and "Haklarımı gör". Hizmet Haklarım lists only the wash entitlement. **No in-app way to request an entitlement** |
| **Sigorta** | Kasko / Trafik: "Kayıtlı değil" | Teklif al, Poliçelerim → Poliçe ekle, Kampanyalı Teklifler |
| **UTTS** | Installation points nearby | "Call to book" (phone) |

## 3. Main user flows

**F1: Book a wash**
Home → Yıkama → nearby stations (filters: Yakınlık, Puan, Şu an açık) → station detail (photos, address, directions,
open-until, distance/ETA, rating, tabs Hizmetler / Galeri / Yorumlar, working hours, service + price)
→ **Hemen Git** (navigate) or **Randevu Al** → booking sheet: day picker (earliest is tomorrow), 2-hour slots
→ "Randevuyu oluştur".

**F2: Receive a service with a QR code**
QR Kod tab → user generates a QR code → shown at the station.

**F3: Try tires / maintenance (B2B without entitlement)**
Home → Lastik or Bakım → "entitlement not defined, ask your fleet manager" → service sheet → "Tamam" / "Haklarımı gör"
→ only the wash entitlement is listed. The flow ends here.

**F4: Insurance**
Home → Sigorta →
- **Teklif al**: form with policy type, read-only vehicle info, national ID, birth date, phone (optional), policy details.
- **Poliçelerim → Poliçe ekle**: type, insurer, policy no, start and end dates, premium (optional). The app promises
  to show **days left until expiry**.
- **Kampanyalı Teklifler**: campaign offers.

**F5: Add an entitlement with a gift code**
Profil → Hediye Kodum Var → enter code → new entitlement is added.

**F6: Notifications**
Bell → inbox. Settings = matrix of **type × channel (in-app, e-mail, push)**:

| Type | Notes |
|---|---|
| Hesap ve güvenlik | Always on |
| Randevu | Confirmations, cancellations, reminders |
| Sigorta | Policy added, expiry approaching |
| Kampanya ve duyurular | Push off by default |
| Hak ve kota | Entitlements and quota |
| Hizmet | Services |

**F7: Ask the assistant**
Robot icon → OtoGPT Asistan chat with vehicle context and suggested questions. When asked about maintenance intervals,
it gives a table and says km and last service date are unknown, but it **offers no action**: you can't enter km,
set a reminder or book from the chat.

**F8: Find a station on the map**
Harita → search / filter (Tümü, Yıkama, Lastik, Bakım) → my location → station.

## 4. Where maintenance reminders fit

| Touchpoint | Placement | Why |
|---|---|---|
| Kilometre field | Araçlarım (currently "Kayıtlı değil") | **Reuse** the existing field as the km input for km-based reminders. For B2B it comes from the fleet (read-only) |
| Insurance end dates | Sigorta → Poliçelerim | **Reuse** policy end dates and the existing Sigorta "expiry approaching" notification instead of duplicating them |
| Notification settings | Profil → Bildirimler | New **"Bakım hatırlatmaları"** row in the type × channel matrix |
| Reminder card | Araçlarım and Home | Shows the next due item (what, when/km) with a clear action |
| Push → detail → book | FCM push → reminder detail → **Book now** | Links the reminder to the matching OtoGPT service (F1 booking). If the B2B user has no entitlement, show the F3 path |
| OtoGPT Asistan | Chat | **V2 hook**: the assistant can set or explain reminders (it already knows the intervals, see F7) |

## 5. Observations

| # | Observation | Where |
|---|---|---|
| a | After signing out and into another account on the same phone, Araçlarım and forms show the new vehicle, but the home header and Profil keep the **previous account's** plate, vehicle, name and masked contact details. Pull-to-refresh does not fix it. Closing and reopening the app does | Home, Profil |
| b | Lastik and Bakım are a **dead end** for B2B users without an entitlement, with no way to request one in-app | Home → Lastik/Bakım |
| c | In the booking sheet, the 19:00–21:00 slot of a station open until 19:00 looks selectable until a day is picked, then turns "Kapalı" | Randevu Al sheet |
| d | The same station shows **3.6 km** on the home card and **15.0 km** on the detail page | Home vs station detail |
| e | Assistant answer contains some typos and mixed Turkish/English | OtoGPT Asistan |

The most important one, (a), is explained in [`first-fix.md`](first-fix.md).
