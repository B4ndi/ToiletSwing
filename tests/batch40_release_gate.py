#!/usr/bin/env python3
"""Test the earlier campaign and the five new 36–40 phone-portrait courses."""

import re
from pathlib import Path

from batch35_release_gate import suite
from visual_roster_audit import REPLAYS

suite.DEFAULT += """
sewing_studio_routes salt_flats_routes salt_flats_contacts skate_bowl_routes phone_repair_routes
lantern_canal_market_routes
"""
suite.VARIANTS = suite.VARIANTS.rstrip() + """
batch35_menu --batch40
batch35_menu --batch40 --tall
sewing_studio_routes --feature
sewing_studio_routes --early
sewing_studio_routes --late
sewing_studio_routes --feature --early
sewing_studio_routes --small --feature --early
sewing_studio_routes --small --late
sewing_studio_routes --fallback
sewing_studio_routes --miss
sewing_studio_routes --small
sewing_studio_routes --small --feature
sewing_studio_routes --small --miss
salt_flats_routes --feature
salt_flats_routes --early
salt_flats_routes --late
salt_flats_routes --feature --early
salt_flats_routes --feature --late
salt_flats_routes --fallback
salt_flats_routes --miss
salt_flats_routes --compact
salt_flats_routes --compact --feature
salt_flats_routes --compact --miss
skate_bowl_routes --feature
skate_bowl_routes --late
skate_bowl_routes --fallback
skate_bowl_routes --miss
skate_bowl_routes --compact
skate_bowl_routes --compact --feature
skate_bowl_routes --compact --miss
phone_repair_routes --feature
phone_repair_routes --early
phone_repair_routes --late
phone_repair_routes --feature --early
phone_repair_routes --feature --late
phone_repair_routes --bailout
phone_repair_routes --strike
phone_repair_routes --compact --strike
phone_repair_routes --miss
phone_repair_routes --compact
phone_repair_routes --compact --feature
phone_repair_routes --compact --miss
lantern_canal_market_routes --feature
lantern_canal_market_routes --late
lantern_canal_market_routes --early
lantern_canal_market_routes --feature --late
lantern_canal_market_routes --compact --fallback
lantern_canal_market_routes --fallback
lantern_canal_market_routes --miss
lantern_canal_market_routes --compact
lantern_canal_market_routes --compact --feature
lantern_canal_market_routes --compact --miss
"""

if __name__ == "__main__":
    roster = Path(__file__).resolve().parent.parent / "CourseProgression.gd"
    keys = re.findall(r'\{"key": "([^"]+)"', roster.read_text())
    if not keys or list(REPLAYS) != keys:
        raise SystemExit("Every roster course needs a real geometry inspection replay.")
    suite.__doc__ = __doc__
    raise SystemExit(suite.main())
