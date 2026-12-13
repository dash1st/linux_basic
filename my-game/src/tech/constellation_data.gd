class_name ConstellationData
extends Resource
## The whole constellation map: every star in a fixed order (the order is the build
## code's bit order, so new stars go at the end). Written by
## tools/data/make_constellation.py into assets/data/constellation.tres.

@export var nodes: Array[ConstellationNodeData] = []
