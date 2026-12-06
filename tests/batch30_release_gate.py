#!/usr/bin/env python3
"""Run the baseline regressions plus the five course-30 portrait replays."""

import batch25_release_gate as suite

suite.DEFAULT += """
batch30_menu mail_train_replay backstage_routes rainy_rooftops_replay
sushi_bar_routes radio_array_routes
"""

suite.VARIANTS = suite.VARIANTS.rstrip() + """
mail_train_replay --optional
mail_train_replay --early
mail_train_replay --optional --early
mail_train_replay --optional --delayed
mail_train_replay --optional --late-rejoin
mail_train_replay --skip
mail_train_replay --optional --miss
backstage_routes --feature
backstage_routes --early
backstage_routes --feature --early
backstage_routes --feature --late
backstage_routes --abort
backstage_routes --miss
rainy_rooftops_replay --feature
rainy_rooftops_replay --feature --early
rainy_rooftops_replay --feature --late
rainy_rooftops_replay --early
rainy_rooftops_replay --low
rainy_rooftops_replay --miss
sushi_bar_routes --feature
sushi_bar_routes --early
sushi_bar_routes --feature --early
sushi_bar_routes --feature --late
sushi_bar_routes --strike
sushi_bar_routes --bailout
sushi_bar_routes --miss
radio_array_routes --feature
radio_array_routes --early
radio_array_routes --feature --early
radio_array_routes --feature --late
radio_array_routes --fallback
radio_array_routes --miss
"""

if __name__ == "__main__":
    suite.__doc__ = __doc__
    suite.main()
