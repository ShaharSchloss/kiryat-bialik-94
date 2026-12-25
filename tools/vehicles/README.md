# Painted vehicles 

Rounded car bodies, wheels and two-wheelers, with every picture painted by script. Invented designs, no makers' badges, no outside pictures.

    python3 shape.py OUT; python3 wheel.py OUT; python3 paint.py OUT
    godot --path game -s tests/bikes4.gd -- RAW; python3 bikes.py RAW OUT

`OUT` is `game/cars4`. The game shows them while `Fleet.painted` is on (the default).
Needs numpy, scipy, Pillow and the Liberation Sans font.
