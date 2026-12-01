# CiteCopy

**Turn a DOI into a correctly formatted APA 7 reference on your iPhone.**

CiteCopy is a SwiftUI iOS app that takes a DOI (or a `doi.org` link), fetches the article's metadata from the Crossref API, and builds an APA 7th edition journal-article reference. You can copy the reference with one tap, or save it under an assignment label and manage it later. Saved references are stored privately for each user in Cloud Firestore.

> Mobile Computing Laboratory (CSE 3218) mini project, Department of Computer Science and Engineering, Khulna University of Engineering & Technology (KUET).

---

## Why CiteCopy?

Writing references by hand is slow and error-prone: initials, capitalisation, italics, page ranges and the DOI link all have rules. Most journal articles already have a DOI, and Crossref publishes the metadata for it. CiteCopy connects the two, and it does so honestly: **it never guesses missing data**. If something is missing or unsupported, it tells you instead of producing a doubtful reference.

## Features

- **Flexible DOI input**: accepts `10.1038/nature14539`, `doi:10.1038/nature14539`, or a `https://doi.org/...` link. Links to other websites and non-DOI text are rejected before any network call.
- **Live Crossref lookup**: fetched with `URLSession` and decoded with `Codable`, with clear messages for not found, offline, rate-limited and server errors.
- **APA 7 formatting**: authors as `Family, I.`, ampersand before the last author, sentence-case title, italic journal and volume, issue, en-dash page ranges, and the DOI link.
- **Warnings, not guesses**: tells you when it adjusted title capitalisation, used "n.d." for a missing year, or could not add initials.
- **One-tap copy**: copies the reference to the clipboard as plain text.
- **Save and organise**: save references under an assignment label, add a note, edit, delete (with confirmation), and sort or filter the list.
- **Duplicate-safe**: saving the same DOI twice opens the existing item.
- **Private cloud storage**: email/password sign-in with Firebase Authentication; each user can only read and write their own data.
- **Offline sample mode**: a switch that uses a built-in sample response so the app can be demonstrated without internet.

## Screenshots

| Sign in | Look up | Reference preview | Copied |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/01-sign-in.png" width="180"> | <img src="screenshots/02-look-up.png" width="180"> | <img src="screenshots/03-reference-preview.png" width="180"> | <img src="screenshots/05-copied-to-clipboard.png" width="180"> |

| Lookup ready | Saved references | Sort and filter | Signed out |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/04-look-up-reference-ready.png" width="180"> | <img src="screenshots/06-saved-references.png" width="180"> | <img src="screenshots/07-saved-references-sort-filter.png" width="180"> | <img src="screenshots/08-signed-out.png" width="180"> |

## Example

Input:

```
https://doi.org/10.1038/nature14539
```

Output:

> LeCun, Y., Bengio, Y., & Hinton, G. (2015). Deep learning. *Nature, 521*(7553), 436–444. https://doi.org/10.1038/nature14539

## How it works

1. **Validate**: `DOIParser` trims and normalises the input, or returns a readable error.
2. **Fetch**: `CrossrefService` requests `https://api.crossref.org/works/{doi}` and decodes the JSON into `Work`.
3. **Format**: `CitationFormatter` builds the APA 7 reference and collects any warnings.
4. **Use**: preview it, copy it, or save it to Firestore under `users/{uid}/references`.

## Architecture

CiteCopy follows **MVVM** with a small service layer.

| Layer | Files |
|---|---|
| Views | `SignInView`, `LookupView`, `ReferencePreviewView`, `SavedReferencesView`, `MainView` |
| View models | `AuthViewModel`, `LookupViewModel`, `SavedReferencesViewModel` |
| Services and logic | `DOIParser`, `CrossrefService` (with an offline `StubLookupService`), `CitationFormatter` |
| Models | `Work`, `Author`, `SavedReference`, `LookupError`, `Route` |
| Security | `firestore.rules` |

Navigation uses `NavigationStack` with a `NavigationPath` and a `Route` enum. State is shared with `@StateObject`, `@EnvironmentObject`, `@ObservedObject`, `@State` and `@Binding`.

## Tech stack

- Swift 5 and SwiftUI (iOS 16.0+)
- Firebase Authentication and Cloud Firestore (Firebase Apple SDK via Swift Package Manager)
- Crossref REST API
- `URLSession` (async/await) and `Codable`

## Data and privacy

Each user's references live under their own path, and the Firestore security rules allow access only to the signed-in owner:

```
match /users/{uid}/references/{referenceId} {
  allow read, write: if request.auth != null && request.auth.uid == uid;
}
```

## Limitations

- Supports **journal articles** with **1–20 individual authors**. Books, conference papers and organisation authors are rejected with a message.
- The formatter cannot recognise proper nouns, so it warns when it changes title capitalisation. Check them before submitting.
- Copied text is plain; apply italics to the journal title and volume in your document.
- Saving needs an internet connection.

## Getting started

1. Open `CiteCopy.xcodeproj` in Xcode 16 or later. Firebase downloads automatically on first open.
2. In Signing & Capabilities, choose your Team and set your own bundle identifier.
3. In the [Firebase console](https://console.firebase.google.com), add an iOS app with that bundle ID, download `GoogleService-Info.plist`, and place it in the `CiteCopy/` folder. The file is not included in this repository.
4. Enable **Email/Password** sign-in, create a Firestore database, and publish the rules from `firestore.rules`.
5. Run on an iPhone simulator or device.

## Author

**Masudul Hoque Sami**, Roll 2207055, 3rd Year 2nd Term, Department of CSE, KUET

Submitted to: Md. Repon Islam (Assistant Professor) and Ms. Most. Kaniz Fatema Isha (Lecturer), Department of CSE, KUET.
