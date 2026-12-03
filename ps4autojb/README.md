This thing launches PS4 exploits on startup using Remote Play.

#### Prerequisites
1. PS4 on the same network
2. PSN account (not recommended) or activated offline account (Run Apollo Save Tool > User Tools > Activate Offline account; watch MODDED WARFARE video about jailbroken PS4 remote play)
3. If you want to run Vue, consider running np-fake-signin payload once and use DNS blocking all the requests to Sony servers. It prevents unwanted screens like 'Update System Firmware' or 'Sign in to PSN'.


#### Run
1. Mount some empty host folder to `/.pyremoteplay` for persistence.
2. Create a new Remote Play connection by running `docker compose run --rm ps4autojb pyremoteplay --register <PS4_IP>`
3. Set environment variables:
  - `PS4_IP=<ps4 local IP>`
  - `RP_USER=<username created in previous step>`
  - `JB_APPLICATION=Internet Browser` if you want to launch a browser with cached webkit exploit 
  - or `JB_APPLICATION=Vue` if you want to launch Vue After Free exploit
4. Run as service: `docker compose up -d ps4autojb`
