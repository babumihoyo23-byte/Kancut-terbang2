# Operation Iron Sky

A complete 2D side-scrolling helicopter arcade game built with Godot 4.

## Run on desktop

1. Install Godot Engine 4.3 or newer.
2. Open this folder in Godot.
3. Import `project.godot`.
4. Press **F6** or the Play button to run.

## Mission 01 test checklist

1. Start **NEW GAME**.
2. Use the left joystick to fly toward the friendly base on the left.
3. Press **PICKUP** three times.
4. Confirm the passenger count changes from 0 to 3.
5. Use **FIRE** to attack hostile units; check that credits increase after a kill.
6. Press **DEPLOY** to buy support troops, tanks, SPAAG, or capped air units.
7. Fly right to the marked landing zone and unload the three soldiers.
8. Confirm the mission-complete screen appears after the third delivery.
9. Open the pause menu and verify Resume and Restart.

Ground units have the requested $0.5–$4 deployment prices and reward $1–$5 by type. Fighter and helicopter deployment prices default to $5 and $4 respectively (matching their kill rewards); each faction is limited to two fighters and three helicopters per mission. Enemy reinforcement choices use a varied random mix and only spend from their available mission budget.

## Android build

1. Install the Android SDK and JDK in Godot's Editor Settings.
2. Install the Android export templates for your Godot 4 version.
3. Open **Project > Export**.
4. Select **Android** and use a release keystore for a store-ready build.
5. Export `builds/OperationIronSky.apk`.

The project uses a 1280x720 virtual viewport stretched to the phone in landscape orientation. The downloadable test APK is debug-signed for sideloading; it is not signed for Google Play.

## Automatic Android releases and updates

Pushes to `main` create a versioned GitHub release with a new arm64 APK. The workflow increases Android's version code on each run. Install the new APK over the existing app; Android keeps its local save data when the package ID and signing key are unchanged. This is a manual APK update, not an automatic download from GitHub.

Before the workflow can publish, add the base64-encoded signing keystore used for the v0.1.0 APK as the repository Actions secret `ANDROID_KEYSTORE_BASE64`. The signing key must remain private and must not be committed to the repository. If the workflow cannot access this same key, Android will reject the APK as an update.