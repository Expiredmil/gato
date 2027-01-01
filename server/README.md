# Gato server on TrueNAS SCALE

Gato uses [PocketBase](https://pocketbase.io) for accounts, photos, messages
and tags. These steps assume a pool called `tank` and an amd64 machine; change
`/mnt/tank/gato` here and in `docker-compose.yml` to match yours.

## Install

1. Create a dataset `tank/gato`.
2. Copy the `pb_migrations` folder into it, for example over SMB or with `scp`.
3. In the TrueNAS shell, download PocketBase and give the data folder to the
   built-in `apps` user (ID 568):

   ```sh
   cd /mnt/ez4/gato
   sudo curl -LO https://github.com/pocketbase/pocketbase/releases/download/v0.40.6/pocketbase_0.40.6_linux_amd64.zip
   echo "0e1f609158ed945f809f8a02ae012aa0427129c66ebb63c1aee76f2c0309373f  pocketbase_0.40.6_linux_amd64.zip" | sha256sum -c
   sudo python3 -m zipfile -e pocketbase_0.40.6_linux_amd64.zip .
   sudo chmod 755 . pocketbase pb_migrations
   sudo chmod 644 pb_migrations/*
   sudo mkdir -p pb_data
   sudo chown 568:568 pb_data
   ```

4. Go to **Apps > Discover Apps > ⋮ > Install via YAML**, name the app `gato`
   and paste in `docker-compose.yml`.
5. Open the `pocketbase` container's shell from the Apps page and create your
   admin account:

   ```sh
   /pb/pocketbase superuser upsert you@example.com 'a-long-password'
   ```

The dashboard is at `http://<truenas-ip>:8090/_/`. The `photos` collection is
created automatically.

## Run the app against it

```sh
flutter run --dart-define=POCKETBASE_URL=http://<truenas-ip>:8090
```

## Before making it public

- **HTTPS:** put it behind HTTPS, for example with a Cloudflare Tunnel that
  points to `http://<truenas-ip>:8090`. Never expose the TrueNAS web interface.
- **Admin access:** block `/_/*` and `/api/collections/_superusers/*` on the
  public address, and use the dashboard from your own network only.
- **Rate limits:** behind a tunnel, all visitors appear to share one IP address
  and so one rate limit. In the dashboard settings, set the trusted proxy header
  to `CF-Connecting-IP`.
- **Email:** set up SMTP in the dashboard. Password reset and email
  verification need it.
- **Backups:** back up `pb_data` to another device. It holds the database and
  all photos.
- **Moderation:** the app has no reporting or blocking yet. Until it does,
  delete unwanted posts from the dashboard.
