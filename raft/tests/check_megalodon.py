"""Check every baked Megalodon frame in Blender.
blender -b raft/art/Apex.blend --python-exit-code 1 -P raft/tests/check_megalodon.py
"""
import json

import bpy
from mathutils.bvhtree import BVHTree


def check():
    scene = bpy.context.scene
    rig = bpy.data.objects['Meg']
    pieces = list(rig.children)
    # Co-planar faces in paired WedgeParts touch exactly. Give the overlap
    # test half a percent of slack to account for float rounding at a seam.
    geometry = [([v.co * 1.005 for v in obj.data.vertices],
                 [p.vertices[:] for p in obj.data.polygons]) for obj in pieces]
    frames = 0
    for name, (start, duration) in json.loads(rig['ranges']).items():
        for frame in range(start, start + duration + 1, 2):
            scene.frame_set(frame)
            trees = [BVHTree.FromPolygons([obj.matrix_world @ v for v in points], polygons)
                     for obj, (points, polygons) in zip(pieces, geometry)]
            remaining = set(range(len(pieces)))
            root = pieces.index(bpy.data.objects['Flank'])
            remaining.remove(root)
            pending = [root]
            while pending and remaining:
                tree = trees[pending.pop()]
                neighbors = [j for j in remaining if tree.overlap(trees[j])]
                pending.extend(neighbors)
                remaining.difference_update(neighbors)
            assert not remaining, (name, frame, [pieces[j].name for j in remaining])
            frames += 1
    print(f'OK: {len(pieces)} attached pieces through {frames} exported Megalodon poses')


check()
