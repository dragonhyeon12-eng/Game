"""What's stuck in it, out of the baths: which model, where, which bone carries it. (x to its left, y up, z the way it faces.)"""
import numpy as np
V = lambda *a: np.array(a, np.float64)
# at: where; n: which way the model's front (z) looks; up: about where its top goes; s: how big. lips: [middle, which way it faces, half its width, half its height]: the skin grown up round it
SET = [
 {"what": "night/wall_drain", "bone": "spine3", "at": V(0.300,2.000,0.02), "n": V(0.42,1,-0.05), "up": V(0,0.0,1), "s": (0.66,0.66,1.6), "lips": [V(0.300,1.970,-0.02), V(0.42,1,-0.05), 0.24, 0.20]},
 {"what": "common/vent", "bone": "spine2", "at": V(-0.345,1.985,-0.10), "n": V(-0.55,1,-0.12), "up": V(0,0.0,1), "s": (0.78,0.78,1.6), "lips": [V(-0.345,1.955,-0.10), V(-0.55,1,-0.12), 0.25, 0.175]},
 {"what": "pool/pool_clock", "bone": "spine4", "at": V(-0.335,2.030,0.43), "n": V(-0.45,1,0.25), "up": V(0.3,0,1), "s": 0.42, "lips": [V(-0.335,2.000,0.43), V(-0.45,1,0.25), 0.145, 0.145]},
 {"what": "pool/pool_hand", "bone": "spine4", "clock": 1},
 {"what": "pool/radiator", "bone": "spine3", "at": V(0.640,1.760,0.05), "n": V(1,0.20,0.05), "up": V(0,1,0.0), "s": (0.46,0.42,0.55)},
 {"what": "pool/inlet", "bone": "spine4", "at": V(0.22,1.60,0.66), "n": V(0.4,-0.5,0.8), "up": V(0,1,0), "s": 0.55},
 {"what": "pool/lifebelt", "bone": "neck1", "ring": 1},
 {"what": "pool/ladder", "leg": "B_L"}, {"what": "pool/valve", "leg": "D_L"},
 {"what": "pool/gauge", "bone": "spine1", "at": V(0.10,1.84,-0.56), "n": V(0.5,0.8,-0.3), "up": V(0,1,0.2), "s": 0.7},
]
