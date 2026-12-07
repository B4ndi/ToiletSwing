#!/usr/bin/env python3
"""Test the old campaign, 70.1 career compatibility, and 31–35 routes."""

import re
from pathlib import Path

from batch30_release_gate import suite
from visual_roster_audit import REPLAYS

suite.DEFAULT += """
batch35_menu early_venue_structure venue_7_12_shells gallery_fixture_contacts tour25_30_solids bakery_routes fossil_dig_routes movie_backlot_routes
kite_beach_routes after_hours_library_routes
"""
suite.VARIANTS = suite.VARIANTS.rstrip() + """
batch35_menu --tall
works_surface_contacts sewer
works_surface_contacts foundry
works_surface_contacts roadworks
works_surface_contacts hardware
works_surface_contacts pottery
works_surface_contacts garden
bakery_routes --feature
bakery_routes --late
bakery_routes --miss
bakery_routes --compact
bakery_routes --compact --feature
bakery_routes --compact --miss
fossil_dig_routes --feature
fossil_dig_routes --miss
fossil_dig_routes --fallback
fossil_dig_routes --compact
fossil_dig_routes --compact --feature
fossil_dig_routes --compact --miss
movie_backlot_routes --feature
movie_backlot_routes --early
movie_backlot_routes --late
movie_backlot_routes --feature --miss
movie_backlot_routes --miss
movie_backlot_routes --compact
movie_backlot_routes --compact --feature
movie_backlot_routes --compact --miss
kite_beach_routes --optional
kite_beach_routes --miss
kite_beach_routes --early
kite_beach_routes --fallback
kite_beach_routes --compact --fallback
kite_beach_routes --compact
kite_beach_routes --compact --optional
kite_beach_routes --compact --miss
after_hours_library_routes --feature
after_hours_library_routes --miss
after_hours_library_routes --fallback
after_hours_library_routes --compact
after_hours_library_routes --compact --feature
after_hours_library_routes --compact --miss
"""

if __name__ == "__main__":
    roster = Path(__file__).resolve().parent.parent / "CourseProgression.gd"
    keys = re.findall(r'\{"key": "([^"]+)"', roster.read_text())
    if not keys or list(REPLAYS) != keys:
        raise SystemExit("The native geometry audit must cover every roster key in order.")
    suite.__doc__ = __doc__
    raise SystemExit(suite.main())
