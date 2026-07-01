# Firestore Schema & Security Rules

Collection names live in `lib/core/constants/firestore_collections.dart`.

## `users/{uid}` — implemented in Feature 1

| Field       | Type      | Notes                                        |
|-------------|-----------|----------------------------------------------|
| name        | string    | From Google display name                      |
| email       | string    | From Google account                           |
| photoUrl    | string?   | Google avatar URL                             |
| role        | string    | `member` (default) or `admin`                 |
| createdAt   | timestamp | Server timestamp, set once on first login     |
| lastLoginAt | timestamp | Server timestamp, refreshed each login        |

Document ID = Firebase Auth `uid`.

## `daily_status/{uid_yyyy-MM-dd}` — implemented (Dashboard + Team)

| Field  | Type      | Notes                                    |
|--------|-----------|------------------------------------------|
| uid    | string    | Owner; doc id is `{uid}_{yyyy-MM-dd}`    |
| status | string    | `in_office` \| `remote` \| `out`         |
| date   | timestamp | The day this status is for               |

## `notices/{autoId}` — implemented (Dashboard)

| Field      | Type      | Notes                          |
|------------|-----------|--------------------------------|
| title      | string    |                                |
| body       | string    |                                |
| authorId   | string    | uid of poster (admin)          |
| authorName | string    | Denormalized for display       |
| pinned     | bool      | Pinned notices sort first      |
| createdAt  | timestamp | Server timestamp               |

## `lunch_polls/{yyyy-MM-dd}` — implemented (Dashboard)

| Field         | Type      | Notes                                             |
|---------------|-----------|---------------------------------------------------|
| date          | string    | `yyyy-MM-dd` (also the doc id)                    |
| createdBy     | string    | Admin uid                                         |
| createdByName | string    | Denormalized                                      |
| options       | array     | `[{ id, label, votes: [uid, ...] }]`              |
| closed        | bool      |                                                   |
| createdAt     | timestamp | Server timestamp                                  |

## `plans/{autoId}` — implemented (Activity)

Team activities people rally around. Admins create them; members RSVP via the
`going` list; an admin completes a plan (and, for distance types, records the
distance, which credits every attendee). Participation drives the monthly
stats + leaderboards.

| Field         | Type      | Notes                                                            |
|---------------|-----------|------------------------------------------------------------------|
| type          | string    | `futsal` `cricksal` `hiking` `bike_ride` `night_out` `run` `other` |
| title         | string    | Defaults to the type label                                        |
| notes         | string    | Optional details / location                                       |
| date          | timestamp | When it happens                                                   |
| createdBy      | string    | Admin uid                                                        |
| createdByName | string    | Denormalized                                                      |
| status        | string    | `upcoming` `completed` `cancelled`                                |
| distanceKm    | number?   | Set on completion for `hiking` / `bike_ride` / `run`              |
| going         | array     | `[{ uid, name, photoUrl }]` — RSVPs                               |
| completedAt   | timestamp?| Set when completed                                                |
| createdAt     | timestamp | Server timestamp                                                  |

## Security Rules (starter — covers Feature 1)

Paste into Firestore Console → Rules. Tighten per-collection as features land.

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    function isSignedIn() { return request.auth != null; }
    function isAdmin() {
      return isSignedIn() &&
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }

    match /users/{uid} {
      allow read: if isSignedIn();
      // A user may create/update only their own profile...
      allow create, update: if isSignedIn() && request.auth.uid == uid
        // ...and must NOT self-promote to admin.
        && request.resource.data.role == 'member';
      allow delete: if false;
    }

    // Anyone signed in can read the team's statuses; you may only write your own.
    match /daily_status/{docId} {
      allow read: if isSignedIn();
      allow create, update: if isSignedIn()
        && request.resource.data.uid == request.auth.uid;
      allow delete: if false;
    }

    // Notices: everyone reads, only admins post.
    match /notices/{noticeId} {
      allow read: if isSignedIn();
      allow create: if isAdmin()
        && request.resource.data.authorId == request.auth.uid;
      allow update, delete: if isAdmin();
    }

    // Lunch polls: everyone reads, only admins create. Members may vote, but a
    // vote update must not change the poll's metadata — only the options array.
    match /lunch_polls/{pollId} {
      allow read: if isSignedIn();
      allow create: if isAdmin()
        && request.resource.data.createdBy == request.auth.uid;
      allow update: if isAdmin()
        || (isSignedIn()
            && request.resource.data.diff(resource.data).affectedKeys()
                 .hasOnly(['options']));
      allow delete: if isAdmin();
    }

    // Activities: everyone reads (leaderboard); you may only log your own.
    match /activities/{activityId} {
      allow read: if isSignedIn();
      allow create: if isSignedIn()
        && request.resource.data.uid == request.auth.uid;
      allow update, delete: if isSignedIn()
        && resource.data.uid == request.auth.uid;
    }

    // Lock everything else until its feature ships.
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

> Note: role escalation to `admin` is intentionally done manually in the console (see SETUP.md §7), so the rule above blocks clients from writing `role: 'admin'`.

> Indexes: `notices` needs a composite index on `(pinned desc, createdAt desc)` —
> Firestore will surface a one-click "create index" link the first time the
> Dashboard loads. The `daily_status` and `activities` range queries use
> single-field indexes (created automatically).
