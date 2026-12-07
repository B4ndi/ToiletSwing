#!/usr/bin/env python3
"""Test all previous release gates and the five new 41–45 portrait courses."""

import re
from pathlib import Path

from batch40_release_gate import suite
from visual_roster_audit import REPLAYS

suite.DEFAULT += """
dragon_parade_routes ice_sculpture_trail_routes ice_sculpture_trail_contacts paper_city_blueprint_routes
wind_up_toy_workshop_routes lake_buoy_regatta_routes legacy_pearl_recovery
"""
suite.VARIANTS = suite.VARIANTS.rstrip() + """
batch35_menu --batch45
batch35_menu --batch45 --tall
dragon_parade_routes --feature
dragon_parade_routes --early
dragon_parade_routes --feature --early
dragon_parade_routes --small --late
dragon_parade_routes --late
dragon_parade_routes --fallback
dragon_parade_routes --miss
dragon_parade_routes --small
dragon_parade_routes --small --feature
dragon_parade_routes --small --miss
ice_sculpture_trail_routes --feature
ice_sculpture_trail_routes --fallback
ice_sculpture_trail_routes --early
ice_sculpture_trail_routes --feature --late
ice_sculpture_trail_routes --compact
ice_sculpture_trail_routes --compact --feature
ice_sculpture_trail_routes --miss
paper_city_blueprint_routes --feature
paper_city_blueprint_routes --early
paper_city_blueprint_routes --late
paper_city_blueprint_routes --decline
paper_city_blueprint_routes --miss
paper_city_blueprint_routes --compact
paper_city_blueprint_routes --compact --feature
paper_city_blueprint_routes --compact --miss
wind_up_toy_workshop_routes --feature
wind_up_toy_workshop_routes --bail
wind_up_toy_workshop_routes --compact --bail
wind_up_toy_workshop_routes --feature --late
wind_up_toy_workshop_routes --miss
wind_up_toy_workshop_routes --compact
wind_up_toy_workshop_routes --compact --feature
wind_up_toy_workshop_routes --compact --miss
lake_buoy_regatta_routes --feature
lake_buoy_regatta_routes --fallback
lake_buoy_regatta_routes --compact --early
lake_buoy_regatta_routes --feature --late
lake_buoy_regatta_routes --compact --miss
lake_buoy_regatta_routes --compact
lake_buoy_regatta_routes --compact --feature
lake_buoy_regatta_routes --miss
"""

if __name__ == "__main__":
    path = Path(__file__).resolve().parent.parent / "CourseProgression.gd"
    keys = re.findall(r'\{"key": "([^"]+)"', path.read_text())
    if not keys or list(REPLAYS) != keys:
        raise SystemExit("Every roster entry needs a native geometry inspection replay.")
    suite.__doc__ = __doc__
    raise SystemExit(suite.main())
