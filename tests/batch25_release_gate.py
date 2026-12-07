#!/usr/bin/env python3
"""Run the pre-iPhone 25-course regression from one exact Godot project tree.

Import assets first with godot --headless --editor --import. The checks use
disposable career saves. Native visual QA is separate (visual_roster_audit.py).
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import subprocess
import tempfile

DEFAULT = """
alpine_cabin_clearance chest_wallet club_rewards cosmetics crane_art crane_east_grip crane_lift_ticket
crane_yard crash_camera cross_course_touch cruise_ship dryer_lift
expansion_aquarium expansion_baggage expansion_canopy expansion_desert expansion_foundry
expansion_hotel expansion_minigolf expansion_museum expansion_pinball expansion_roster expansion_sewer
finish_pad giant_bathroom intro_camera level1_tutorial level_select_progression lower_catch
museum_hall_pass playtest_level_menu prototype_clock prototype_festival prototype_gondola
prototype_laundry prototype_layout_common prototype_orbit rail_grind ride_contact_qa
rounded_course_shapes shitter_speech shopping_atrium signature_cue skin_art
skin_reward_portrait skin_reward_pool skin_sticker_atlas toilet_edition spooder_prize menu_touch_gestures release_menu home_album_portrait spectator_ragdolls ui_poolside venue_hull_contact water_park water_park_attractions water_park_curved_shore
water_park_live_rejoin water_park_ordinary_route water_park_slide_autolock water_park_slide_shortcut
workshop_routes clay_garden_replay batch_record_shop
"""
VARIANTS = """
skin_reward_portrait --small
menu_touch_gestures --small
home_album_portrait --tall
water_park_ordinary_route --early-return
cruise_ship --sheltered
cruise_ship --port-cut
cruise_ship --sheltered --early
shopping_atrium --high
shopping_atrium --high --early
prototype_festival --wheel
prototype_festival --wheel --near-miss
prototype_festival --early
prototype_laundry --spin-cycle
prototype_laundry --spin-early
prototype_laundry --spin-miss
prototype_clock --chime
prototype_clock --bell-feint
prototype_orbit --wormhole
prototype_orbit --low-rift
prototype_orbit --low-rift --late-catch
prototype_orbit --key-retry
prototype_orbit --key-locked
prototype_orbit --rift-miss
museum_hall_pass --normal
museum_hall_pass --painting
museum_hall_pass --both
museum_hall_pass --decline
museum_hall_pass --near
museum_hall_pass --late
museum_hall_pass --wipe
expansion_pinball --feature
expansion_pinball --miss
expansion_museum --feature
expansion_museum --miss
expansion_minigolf --feature
expansion_minigolf --miss
expansion_foundry --feature
expansion_foundry --miss
expansion_canopy --signature
expansion_canopy --miss
expansion_desert --signature
expansion_desert --miss
expansion_hotel --optional
expansion_baggage --optional
workshop_routes --early
workshop_routes --feature
workshop_routes --feature --early
workshop_routes --feature --late
workshop_routes --rail --early
workshop_routes --miss
workshop_routes --rail
workshop_routes --hardware
workshop_routes --hardware --feature
workshop_routes --hardware --early
workshop_routes --hardware --feature --early
workshop_routes --hardware --feature --late
workshop_routes --hardware --miss
clay_garden_replay --signature
clay_garden_replay --signature --early
clay_garden_replay --signature --free-bowl
clay_garden_replay --wipe
clay_garden_replay --garden
clay_garden_replay --garden --signature
clay_garden_replay --garden --signature --late
clay_garden_replay --garden --wipe
batch_record_shop --cut
batch_record_shop --delayed
batch_record_shop --cut --delayed
batch_record_shop --miss
"""

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--project", default=".")
    ap.add_argument("--logs", required=True)
    ap.add_argument("--jobs", type=int, default=3)
    ap.add_argument("--fps", type=int, default=120)
    ap.add_argument("--only", action="append", default=[])
    args = ap.parse_args()
    out = Path(args.logs).resolve()
    out.mkdir(parents=True, exist_ok=True)
    project = Path(args.project).resolve()
    scenarios = [[name] for name in DEFAULT.split()] + [ln.split() for ln in VARIANTS.strip().splitlines()]
    if args.only:
        scenarios = [r for r in scenarios if r[0] in args.only]
    if not scenarios:
        ap.error("No matching scenarios")
    def case(words):
        label = "__".join(token.lstrip("-") for token in words)
        log = out / (label + ".log")
        with tempfile.TemporaryDirectory(prefix="swing-25-qa-") as temp:
            env = dict(os.environ)
            for name in ("CACHE", "CONFIG", "DATA"):
                key = Path(temp) / name.lower()
                key.mkdir()
                env["XDG_" + name + "_HOME"] = str(key)
            # This legacy test waits a bounded number of process frames
            # through the full intro. One process frame per physics step.
            render_fps = 60 if words[0] in {"cross_course_touch", "shitter_speech"} else args.fps
            argv = ["godot", "--headless", "--fixed-fps", str(render_fps), "--path", str(project),
                "--script", "res://tests/" + words[0] + ".gd"]
            if len(words) > 1:
                argv.extend(["--", *words[1:]])
            # This scenario opens 50 real course scenes and menus in succession.
            timeout = 420 if words[0] == "level_select_progression" else 200
            try:
                with log.open("w") as dest:
                    result = subprocess.run(argv, env=env, stdout=dest, stderr=subprocess.STDOUT, timeout=timeout)
                code = result.returncode
            except subprocess.TimeoutExpired:
                code = 124
            if code == 0 and "SCRIPT ERROR" in log.read_text(errors="replace"):
                code = 1
        print(f"{label}\t{code}", flush=True)
        (out / (label+".status")).write_text(f"{label}\t{code}\n")
        return code
    with ThreadPoolExecutor(max_workers=args.jobs) as team:
        result = list(team.map(case, scenarios))
    print("Checked",len(result),"passed",result.count(0),flush=True)
    return int(any(result))

if __name__ == "__main__":
    raise SystemExit(main())
