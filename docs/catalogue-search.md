# Public place search

A collection group includes every collection named `places`. A blanket list grant would expose documents such as `wishList/{uid}/places/{id}`. The group rule checks the entire parent path. An unbounded query cannot prove that restriction and must fail. The Android client reads the public city list, uses a direct city query for an exact city name in either language, and otherwise searches the public subcollections in batches. The session reuses successful reads. Failed reads can be retried.

## Verification on the local Firestore emulator

Use a demo project. Seed synthetic documents with the emulator admin connection. Run the checks below as a signed-out client.

1. Seed `cities/Cairo/places/Tower` and `wishList/user/places/secret`.
2. Query the places group with a document ID filter using the full Cairo document reference in a one-element IN list. Expect the Tower document. Repeat with the private reference and expect permission denied.
3. Repeat the negative case under `users/user`, `customizePlan/user`, `sharedPlans/plan` and `cities/Cairo/private/user`. Also check direct document reads and the unfiltered group query. All must be denied.
4. List `cities/Cairo/places` directly. Expect success. Attempt a guest write to the public place and expect permission denied.

These checks passed on the Firestore emulator before deployment. The shared plan membership and invitation policy is separate from the public catalogue. The release must not broaden that policy.
