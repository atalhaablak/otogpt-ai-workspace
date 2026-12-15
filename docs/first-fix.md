# First thing I would fix

**Stale account data after switching accounts on the same phone** ([observation (a)](app-map.md#5-observations)).
After signing out and signing in to another account on the same device, Araçlarım and the forms show the new vehicle,
but the home header and Profil keep showing the previous account's plate, vehicle, name and masked contact details.
Pull-to-refresh does not fix it, and only closing and reopening the app does. I would fix this first because it is a
**privacy issue** (one user's personal data shown to another, a KVKK risk), not a cosmetic bug. It also hits the B2B
model directly: B2B login is per vehicle (plate + password) and company phones change hands between drivers, so
switching accounts is normal. On top of that, the screen contradicts itself about which vehicle is active, which
undermines trust in every action that follows, such as booking. The likely cause is user-scoped in-memory state
(Riverpod providers or caches) that is not reset on sign-out. The FCM token may also stay bound to the previous user,
which would send their notifications to the wrong person. **Not verified**, since there is no source access. The fix:
invalidate all user-scoped providers and caches on sign-out and account switch, re-register the FCM token for the new
user (and unbind it for the old one), and add an **A → B account-switch test** that asserts nothing from account A is
visible after signing in as B.
