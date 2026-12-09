import os
import json
import argparse
import random
	
def generate(data_dir, output, title="", info="", icon_path="", bgm="", like=-1, star=-1, bookMark=-1):
    files = sorted(
        f for f in os.listdir(data_dir)
        if f.lower().endswith(('.jpg', '.png'))
    )
    if not files:
        with open(output, 'w', encoding='utf-8') as f:
            json.dump({'list': []}, f, ensure_ascii=False, indent=4)
        return

    data = {}
    data['list'] = []
    item = {}
    item['type'] = 'image'
    if(len(title)):
        item['title'] = title
    else:
        item['title'] = os.path.basename(os.path.abspath(data_dir))
    if(len(info)):
        item['info'] = info
    else:
        item['info'] = os.path.basename(os.path.abspath(data_dir))
    item['path'] = []
    for file in files:
        file_path = os.path.abspath(os.path.join(data_dir, file))
        item['path'].append('file://{}'.format(file_path))
    if(len(bgm)):
        if '://' in bgm:
            item['bgm'] = bgm
        else:
            item['bgm'] = 'file://{}'.format(os.path.abspath(bgm))
    if(len(icon_path)):
        item['icon'] = 'file://{}'.format(os.path.abspath(icon_path))
    if(like != -1):
        item['like'] = like
    else:
        item['like'] = random.randint(0, 1000)
    if(star != -1):
        item['star'] = star
    else:
        item['star'] = random.randint(0, 1000)
    if(bookMark != -1):
        item['bookMark'] = bookMark
    else:
        item['bookMark'] = random.randint(0, 1000)

    data['list'].append(item)
    
    with open(output, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=4)
    
if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--dataDir", type=str, required=True)
    parser.add_argument("--output", type=str, required=True)
    parser.add_argument("--title", type=str, default="")
    parser.add_argument("--info", type=str, default="")
    parser.add_argument("--icon", type=str, default="")
    parser.add_argument("--bgm", type=str, default="")
    parser.add_argument("--like", type=int, default=-1)
    parser.add_argument("--star", type=int, default=-1)
    parser.add_argument("--bookMark", type=int, default=-1)
    args = parser.parse_args()
    generate(args.dataDir, args.output, args.title, args.info, args.icon, args.bgm, args.like, args.star, args.bookMark)
