from pathlib import Path
p=Path(__file__).resolve().parent
for src in ['kit.py','structure.py','props.py','village.py']:
    exec(compile((p/src).read_text(),src,'exec'))
create('T_Tea')
