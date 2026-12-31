#!/usr/bin/env python3
"""Generates the fixed bench inputs: 1024 random v4 uuids + 1024 random ulids (seeded)."""
import random, uuid as uuidlib

random.seed(42)
with open("uuids.txt", "w") as f:
    for _ in range(1024):
        f.write(str(uuidlib.UUID(int=random.getrandbits(128))) + "\n")

ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
def ulid_of(hi, lo):
    x = (hi << 64) | lo
    chars = []
    for i in range(26):
        chars.append(ALPHABET[(x >> (125 - 5 * i)) & 31])
    return "".join(chars)

with open("ulids.txt", "w") as f:
    for _ in range(1024):
        f.write(ulid_of(random.getrandbits(64) & 0xFFFFFFFFFFFF, random.getrandbits(64)) + "\n")
