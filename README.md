# DoodhSathi Admin

Issues DoodhSathi licences and keeps the register of who holds one.

This is the vendor's tool. It never goes to a dairy.

## What it does

- Issues a licence key from a form, signed with your private key
- Keeps a record of every dairy: name, code, village, phone, what they paid,
  when their licence runs out
- Shows who is due for renewal, soonest first
- Keeps the exact key text that was sent, so a dairy that lost the message
  can be sent the same key again rather than a new one
- Copies a ready-made WhatsApp message: a greeting, what to do with it, then
  the key

It works entirely offline. There is no server and nothing to sign in to.

## Running it

```sh
flutter run -d macos
```

The first run has no signing key, so nothing can be issued. Open **Signing
key** and either paste the private key you already have, or make one.

## The signing key

A licence is signed with a private key that only you hold. The app holds the
matching public half, which can check a licence and cannot make one.

The key is kept as `signing-key.txt` inside the app's own folder. The app is
sandboxed, so that folder is under `~/Library/Containers/` and no other app
can reach it. **The Signing key page prints the exact path** — read it there
rather than guessing, because it differs between a debug run and a release
build.

What keeps the key from somebody holding the machine is FileVault, and
nothing else, so **FileVault must be on**. A copy belongs somewhere else as
well — a password manager, or paper in a safe.

**If this key is lost, no licence can ever be issued or renewed for any
dairy already running the app**, because every copy of the app checks
against this one public key. The licences already issued go on working;
there is simply no way to make another.

Build the app with the matching public half:

```sh
flutter build macos --dart-define=LICENCE_PUBLIC_KEY=<the public key>
```

The Signing key page prints that command with your key already in it.

## The register

Kept beside the key, as `register.json`, with one copy per day of what it
was before in `backups/`. Plain JSON on purpose: it can be read, backed up and repaired
with a text editor, which matters more here than speed.

Neither file is in this repository, and `.gitignore` refuses them.

## The licence format

Shared with the app, as `packages/doodhsathi_licence` in the DoodhSathi
repository, which this project depends on by path:

```
../DoodhDetu-main/packages/doodhsathi_licence
```

So the two checkouts sit side by side. Held as two copies instead, the
format the app reads and the format issued here would agree until the day
one of them was edited, and the first anyone would learn of it is a dairy,
on a morning, holding a licence its machine will not accept.

## Tests

```sh
flutter test
```
