#!/usr/bin/env python3

import asyncio
import logging
import os
from collections import deque
from enum import IntEnum
from time import time
import requests
from pyremoteplay import RPDevice

logger = logging.getLogger(__name__)

PS4_IP = os.getenv('PS4_IP')
if not PS4_IP:
    raise ValueError('PS4_IP env var is not set')
profiles = RPDevice.get_profiles('/.pyremoteplay/.profile.json')
if not profiles.usernames:
    raise ValueError('No profiles in pyremoteplay. Create new by running pyremoteplay --register <PS4_IP>')
USERNAME = os.getenv('RP_USER') or profiles.usernames[0]
JB_APPLICATION = os.getenv('JB_APPLICATION') or 'Internet Browser'


async def main():
    print('Starting')
    device = MyDevice(PS4_IP)

    status_log = deque([Status.unknown] * 2, 2)
    status_start_time = time()
    status_duration = 0
    while True:
        await asyncio.sleep(1)

        old_status, last_status = status_log
        next_status = Status.offline if not await device.async_get_status() else Status.from_code(device.status_code)

        if next_status == last_status:
            continue
        print(f'\nStatus change {old_status.name} > {last_status.name} > {next_status.name}')
        status_log.append(next_status)
        now = time()
        status_duration = now - status_start_time
        status_start_time = now

        if next_status != Status.online or last_status != Status.offline:
            print("Not 'offline > online'. Doing nothing.")
            continue

        # starting  here we're handling transition from last_status=offline to next_status=online
        # with respect to old_status (which can be online, standby or unknown)
        # standby goes offline for about 40 seconds within first minute after switching to rest mode
        # resuming from standby gives about (IFORGOTTOMEASURE) seconds of offline status
        # full reboot gives 50-60 seconds of offline status
        # the longest legitimate offline I got with standby is this:
            # - set 'suspend applications' in Rest Mode settings to False
            # - switch to rest mode
            # - wait for offline status
            # - wait ~20-30 seconds
            # - press 'PS' button
            # total offline time in this case is 65 seconds
        required_duration = 45 if old_status == Status.online else 70
        should_run = status_duration >= required_duration
        print(f"device status was '{last_status.name}' for {int(status_duration)} seconds")
        if should_run:
            print('running jb')
            try:
                if not await run_jb(device):
                    print('something went wrong')
            except Exception as e:
                print('failed to run :(')
                print(e)
            finally:
                device.disconnect()
        else:
            print(f'not running: transition from {old_status.name} to {next_status.name} '
                  f'requires at least {required_duration} seconds of offline betwen them to '
                  f'run jb on change to {next_status.name}')


async def run_jb(d: 'MyDevice'):
    if await ping_goldhen(0.2, 1):
        print('Already jailbroken!')
        return True
    if d.app_id:
        print(f'Device is running application {d.app_id}: {d.app_id}; skipping')
        return False
    if not d.create_session(USERNAME, profiles=profiles):
        print('failed to create session')
        return False
    attempts = 0
    while True:
        if attempts > 5:
            print('failed to device.connect()')
            print('retries exceeded')
            return False
        try:
            if await d.connect():
                break
            else:
                print('device.connect() failed; retrying')
        except requests.exceptions.ConnectionError as e:
            print(f'device.connect() failed fith error:\n{e}')
            print('retrying')
        attempts += 1
        await asyncio.sleep(1)

    print("waiting for session")
    if not await d.async_wait_for_session(3):
        print("session didn't become ready")
        return False
    print('session is ready; starting doing things')


    d.session.enable_keyboard()
    # without this sleep and warmup few initial events may pile up in queue
    # plus sometimes session starts before the home pages becoms interactive
    await d.spam(3, ['right'] * 5, 0.3)

    # open library and go to search
    await d.spam(['r1', 'cross', 1, 'up', 0.1, 'cross', 1], hold=0.2, delay=0.6)

    # search for internet browser
    await d.async_send_text(JB_APPLICATION)
    await asyncio.sleep(1)

    # run browser
    await d.spam([0.5, 'down', 'cross', 'cross'], delay=0.16)
    print('done doing things')
    if not await ping_goldhen(1, 25, 'finaly suces :)', 'stil not suces :('):
        print("couln't ping goldhen; that may be an error; or not")
        return False
    print('successfully pinged goldhen congratulations')
    d.go_home()
    return True


async def ping_goldhen(interval, timeout, success_message=None, fail_message=None):
    _, writer = None, None
    start = time()
    while time() - start < timeout:
        try:
            _, writer = await asyncio.open_connection(PS4_IP, 3232)
            if success_message is not None:
                print(success_message)
            return True
        except Exception:
            if fail_message is not None:
                print(fail_message)
            await asyncio.sleep(interval)
        finally:
            if writer is not None:
                writer.close()
                await writer.wait_closed()
    return False


class Status(IntEnum):
    unknown = -1
    offline = 0
    online = 200
    standby = 620

    @classmethod
    def from_code(cls, code: int | None):
        if code in (200, 620):
            return cls(code)
        if code is None or code == 0:
            return cls.offline
        return cls.unknown


class MyDevice(RPDevice):
    async def tap(self, button, *, hold=0.1, delay=0.1):
        if isinstance(button, int|float):
            await asyncio.sleep(button)
            return
        await self.controller.async_button(button, 'press')
        await asyncio.sleep(hold)
        await self.controller.async_button(button, 'release')
        await asyncio.sleep(delay)

    async def spam(self, *iterables, hold=0.08, delay=0.08):
        for buttons in iterables:
            if isinstance(buttons, int|float|str):
                await self.tap(buttons, hold=hold, delay=delay)
                continue
            for b in buttons:
                await self.tap(b, hold=hold, delay=delay)


if __name__ == "__main__":
    asyncio.run(main())
