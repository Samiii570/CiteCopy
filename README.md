# CiteCopy: setup, run and viva guide

## 1. Open the Xcode project

1. Double-click `CiteCopy.xcodeproj` (Xcode 16 or later). Firebase (Auth, Firestore, Core) is already added as a Swift package and downloads on first open.
2. Target CiteCopy > Signing & Capabilities: pick your Team and change the bundle identifier from `com.example.CiteCopy` to your own, for example `com.yourname.CiteCopy`.
3. Deployment target is iOS 16.0.

All sources live in the `CiteCopy/` folder. It is a synchronized folder: any file you put in it is added to the app target automatically.

## 2. Firebase

1. Firebase Console > Add project. Add an **iOS app** with the exact bundle ID from step 1.2.
2. Download `GoogleService-Info.plist` and put it in the `CiteCopy/` folder (next to `CiteCopyApp.swift`). The app crashes at launch without it.
3. Console > Authentication > Sign-in method > enable **Email/Password**.
4. Console > Firestore Database > Create database (production mode is fine).
5. Console > Firestore > Rules: paste `firestore.rules` and Publish.

Optional: set `Config.contactEmail` in `CrossrefService.swift` to your email (Crossref's polite pool).

## 3. File map

| File | Role |
|---|---|
| `CiteCopyApp.swift` | `@main`, `FirebaseApp.configure()`, owns `AuthViewModel` |
| `Models.swift` | `Work`/`Author` Codable models, `LookupError`, `SavedReference`, `Route` |
| `DOIParser.swift` | Trim, accept raw DOI or doi.org link, reject other hosts |
| `CrossrefService.swift` | `DOILookupService` protocol, `URLSession` service, offline stub |
| `CitationFormatter.swift` | APA 7 text, returns `FormattedCitation` with a `(text, warning)` summary tuple |
| `AuthViewModel.swift`, `LookupViewModel.swift`, `SavedReferencesViewModel.swift` | State and logic |
| `SignInView`, `LookupView`, `ReferencePreviewView`, `SavedReferencesView`, `MainView` | Screens |
| `LabConcepts.swift` | Lab 1 syntax the app doesn't need, for the viva |
| `firestore.rules` | Per-user security rules |

## 4. Test before the demo

- [ ] `10.1038/nature14539` and `https://doi.org/10.1038/nature14539` give the same result:
  `LeCun, Y., Bengio, Y., & Hinton, G. (2015). Deep learning. Nature, 521(7553), 436–444. https://doi.org/10.1038/nature14539`
- [ ] `hello`, `https://example.com/10.1038/x` and an empty field give a message with no network call.
- [ ] `10.9999/doesnotexist` gives "not found". Airplane mode gives the offline error with Retry.
- [ ] Copy, then paste into Notes.
- [ ] Save under "Machine Learning", reopen, change the label, delete (with confirmation).
- [ ] Save the same DOI twice: it opens the existing item.
- [ ] Sign out and sign in: the saved items are still there.
- [ ] Second account sees an empty list. In the Firebase Rules Playground, a read of another uid's path is denied.
- [ ] Run on the actual presentation device with Wi-Fi.

Known limits: the formatter cannot recognize proper nouns, so it warns when it changes capitalization. Organization authors, more than 20 authors and non-journal types are rejected with a message. Saving while offline waits for the server, so demo the save with internet.

## 5. Demo sequence

Sign in > look up the verified DOI > show title and reference > Copy > Save under *Machine Learning* > Saved References > open > change the label > delete. Then try one bad DOI. For the live modification, open the filter button in Saved References (Newest/Oldest and assignment filter are already wired to `newestFirst` and `filterLabel`).

## 6. Lab coverage: where to point

| Lab | Where it appears |
|---|---|
| 1 | `let`/`var`, interpolation, `guard`, optional binding, `??` (`CitationFormatter`, `SavedDetailView`); exhaustive `switch` (`LookupView.stateView`); `for` over authors; closed range `1...20`; tuple `summary`; sorting closure (`visibleReferences`); extras in `LabConcepts.swift` |
| 2 | `Text`, `Image`, `Button`, `TextField`, stacks, `List`; struct models vs class view models; protocol `DOILookupService`; computed (`isFormValid`, `citationText`), `static` (`CrossrefService.host`), `lazy` (`decoder`) |
| 3 | `@State` DOI input, `@Binding` in `DOIField` and `path`, `NavigationStack`, `NavigationPath` (opens preview), `NavigationLink` (saved items) |
| 4 | `FirebaseApp.configure()`, Auth sign-up/in/out, Firestore create/read/update/delete, snapshot listener removed on sign-out, rules |
| 5 | `URLSession`, `Codable`, `CodingKeys`, `ObservableObject`/`@Published`, `@StateObject` (MainView), `@ObservedObject` (screens), `@EnvironmentObject` (auth) |

## 7. Viva answers in one line each

- **DOI**: a permanent identifier for a publication; `doi.org` redirects to it.
- **Crossref**: a public registry returning JSON metadata for a DOI.
- **`message` wrapper**: Crossref puts the work inside `{"status":..., "message": {...}}`, so `CrossrefResponse` decodes the wrapper and the app uses `.message`.
- **Optional fields**: `Codable` optionals plus `guard let` for required fields and `??` for display defaults. Nothing is invented.
- **View model owners**: `MainView` owns `LookupViewModel` and `SavedReferencesViewModel` (`@StateObject`); the app struct owns `AuthViewModel`; child views use `@ObservedObject` or `@EnvironmentObject`.
- **`@State` vs `@Binding`**: `@State` owns the value; `@Binding` is a two-way reference to a value owned elsewhere.
- **`NavigationPath`**: `LookupView.runLookup()` appends `Route.preview` after a successful lookup.
- **Firestore read vs update**: read is the snapshot listener on `users/{uid}/references`; update calls `updateData` on one document (label, note, `updatedAt`).
- **Why another account can't see it**: the data lives under the user's own uid path, and the rule requires `request.auth.uid == uid`.
