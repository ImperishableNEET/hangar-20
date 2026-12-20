from collections import defaultdict
from pathlib import Path
import json, hashlib

def segments(path):
    out=defaultdict(bytearray)
    segment='GAME'
    for line in Path(path).read_text().splitlines():
        if line.startswith('.segment'):
            segment=line.split('"')[1]
        elif '.byte' in line:
            out[segment].extend(map(int,line.split('.byte')[1].split(',')))
    return out

def data_blocks():
    blocks={}
    for name in ('music','tables'):
        for segment,data in segments(name+'.inc').items():
            blocks[name+segment]=data
    blocks['level']=Path('packed.bin').read_bytes()
    return blocks

def link():
    config=json.loads(Path('layout.json').read_text())
    program=bytearray(Path('engine.bin').read_bytes())
    for name,data in data_blocks().items():
        offset,size=config['blocks'][name]
        if size!=len(data) or any(program[offset:offset+size]):
            raise ValueError('Unexpected table layout for '+name)
        program[offset:offset+size]=data
    if hashlib.sha256(program).hexdigest()!=config['sha256']:
        raise ValueError('Program verification failed')
    return bytes(program)
