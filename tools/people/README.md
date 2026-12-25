# The people

Bodies and expressions start from the MakeHuman base mesh (CC0 1.0). Clothes are simulated on
them, folds and shadows are painted into one shared picture, and everything is cut into pieces
(tops, sleeves, bottoms, heads, haircuts, shoes) that the game puts together. All faces are
invented: no photos, no real people, nothing taken from other games.

    export MAKEHUMAN=/path/to/makehuman WORK=/tmp/people
    mkdir -p $WORK/w5/atlas $WORK/w5/pieces $WORK/f3 $WORK/s3 $WORK/old
    python3 garment.py m tee 600          # every cut, for m and f
    python3 bake.py; python3 wear.py pic:tee m:tee f:tee m:@tee m:@legs ...
    python3 face5.py 0 1 2 3 4 5 6 7 8 9
    python3 hair5.py                      # all thirteen haircuts
    python3 misc5.py                      # eyes, skirt, shoes, bag; writes w5/people3.png
    cp $WORK/w5/people3.png ../../game/textures/
    godot --headless --path ../../game -s tests/pack_people.gd -- $WORK/w5/pieces

Needs numpy, scipy and Pillow.
