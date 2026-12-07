#!/usr/bin/env python3
"""Check the 50-course launch candidate and all previous regression gates."""
import re
from pathlib import Path

from batch45_release_gate import suite
from visual_roster_audit import REPLAYS

suite.DEFAULT += "\ngroomer_routes echo_cavern_routes plumbing_dispatch_routes last_roll_warehouse_routes royal_throne_routes launch_tour_complete course_ratings course_prompt_polish crash_audio\n"
suite.VARIANTS = suite.VARIANTS.rstrip() + """
batch35_menu --batch50
batch35_menu --batch50 --tall
launch_tour_complete --compact
level1_tutorial --compact
course_prompt_polish --compact
echo_cavern_routes --feature
echo_cavern_routes --fallback
echo_cavern_routes --miss
echo_cavern_routes --compact
echo_cavern_routes --compact --feature
echo_cavern_routes --compact --fallback
echo_cavern_routes --compact --miss
royal_throne_routes --feature
royal_throne_routes --bail
royal_throne_routes --miss
royal_throne_routes --compact
royal_throne_routes --compact --feature
royal_throne_routes --compact --bail
royal_throne_routes --compact --miss
royal_throne_routes --early
royal_throne_routes --feature --late
groomer_routes --feature
groomer_routes --bail
groomer_routes --miss
groomer_routes --compact
groomer_routes --compact --feature
groomer_routes --compact --bail
groomer_routes --compact --miss
groomer_routes --early
groomer_routes --late
echo_cavern_routes --early
echo_cavern_routes --feature --early
echo_cavern_routes --compact --feature --early
last_roll_warehouse_routes --feature
last_roll_warehouse_routes --recovery
last_roll_warehouse_routes --miss
last_roll_warehouse_routes --compact
last_roll_warehouse_routes --compact --feature
last_roll_warehouse_routes --compact --recovery
last_roll_warehouse_routes --compact --miss
plumbing_dispatch_routes --feature
plumbing_dispatch_routes --fallback
plumbing_dispatch_routes --early
plumbing_dispatch_routes --feature --late
plumbing_dispatch_routes --miss
plumbing_dispatch_routes --compact
plumbing_dispatch_routes --compact --feature
plumbing_dispatch_routes --compact --fallback
plumbing_dispatch_routes --compact --miss
last_roll_warehouse_routes --early
last_roll_warehouse_routes --compact --early
last_roll_warehouse_routes --late
last_roll_warehouse_routes --feature --late
"""

if __name__ == "__main__":
    path = Path(__file__).resolve().parent.parent / "CourseProgression.gd"
    keys = re.findall(r'\{"key": "([^"]+)"', path.read_text())
    if len(keys) != 50 or list(REPLAYS) != keys:
        raise SystemExit("Every one of the 50 courses needs a native visual replay.")
    suite.__doc__ = __doc__
    raise SystemExit(suite.main())
