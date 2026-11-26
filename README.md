# Som Local
 
A mobile app that connects local shops, shoppers and merchant associations in one place. It was my final degree project in Computer Science at UAB, graded **9.4/10**.

## The problem
 
Local shops struggle to keep up with digital shopping habits, where big online platforms set the pace. There are initiatives to give them visibility, but most focus on one sector or one town and don't fit what shop owners and customers actually need.

## What it does
 
One app, four roles:
 
- **Shoppers** find shops on an interactive map, browse products and promotions, save favourites and leave reviews.
- **Shops** manage their profile and products, answer reviews, join associations and take part in their campaigns.
- **Associations** bring shops together and launch joint campaigns.
- **Admins** manage shops, associations and users from a dashboard.

  ## Design
 
I designed the full app in Figma before writing code: user flows, use-case diagrams, a colour palette and every screen for each role.

## Tech stack
 
**App:** Flutter, Dart, Provider
**Backend:** Firebase (Auth, Firestore, Storage, App Check)
**Maps:** Google Maps and geocoding
 
```text
lib/
  views/      screens for each role: client, comerç, associacio, admin, auth
  services/   Firebase access: auth, reviews, campaigns, adhesions, storage, geocoding
  models/     data models
  widgets/    shared UI components
```
 
## Run it locally
 
```bash
git clone https://github.com/albacolomer/SomLocal.git
cd SomLocal
flutter pub get
# create a .env file with FIREBASE_*_API_KEY values and GOOGLE_MAPS_API_KEY
flutter run
```
 
## What's next
The MVP leaves room for online ordering and delivery logistics.
