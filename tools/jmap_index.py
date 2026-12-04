"""Build a compact class index (name -> super, props, funcs) from a UE4SS .jmap dump."""
import json, sys, pickle
d = json.load(open(sys.argv[1], encoding='utf-8'))
objs = d['objects']
idx = {}
types = {}
for path, o in objs.items():
    t = o.get('type'); types[t] = types.get(t, 0) + 1
    if t in ('Class', 'ScriptStruct', 'Struct'):
        idx[path] = {
            'type': t,
            'super': o.get('super_struct') or o.get('super'),
            'props': [(p.get('name'), (p.get('type') if isinstance(p.get('type'), str) else json.dumps(p.get('type'))), p.get('offset')) for p in o.get('properties', [])],
            'funcs': [c for c in o.get('children', []) if objs.get(c, {}).get('type') == 'Function'],
        }
print(types)
sample = next(o for o in objs.values() if o.get('type') == 'Class' and o.get('properties'))
print(json.dumps({k: (v if k != 'properties' else v[:2]) for k, v in sample.items() if k != 'property_values'}, indent=1)[:2500])
pickle.dump(idx, open(sys.argv[2], 'wb'))
print(len(idx), 'structs/classes indexed')
