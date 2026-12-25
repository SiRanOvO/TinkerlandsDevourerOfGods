"""Map all four dialogue groups in the supplied archive to bilingual battle cues."""
import json
import re
from art import SOURCE, INFERNUM, directory, entry

ZH = {
    'Phases': [
        '你不是神...|但你的灵魂仍是我的盛宴！',
        '你比大多数人都强，可别得意忘形！',
        '还没完呢，小鬼！',
        '神！|不惧死亡！',
    ],
    'Head': [
        '跪下，虫子！','我倒要看看，你还能撑多久……','已经累了吗？','你会和他们一样倒下！',
        '放弃吧！你我都能省点力气。','乖乖让我了结你！','真是荒唐……！','你是怎么做到的？！',
        '你在耍我吗？！','你怎么还不去死？！','倒下！','消失吧！','死！',
    ],
    'Running':['你逃不了一辈子！','怎么了？！跑不动了？！'],
    'Death':['真是……难以下咽。','美味……这才是神该享用的盛宴！','这回就别再爬起来了！','弱不禁风。','可悲！跑了这么久，|碰一下就死了？！'],
}


def farewell():
    # Repeated calls are separate beats in Infernum's last-words sequence.
    texts=[]
    with INFERNUM.open('rb') as f:
        table=directory(f,'InfernumMode','2.0.1.35')
        for language in ('en-US','zh-Hans'):
            text=entry(f,table,'Localization/'+language+'.hjson').decode('utf-8-sig')
            by_id=dict(re.findall(r'(?m)^\s*DoGDeath([1-5]):[ \t]*(.+?)\s*$',text))
            texts.append([by_id[str(i)] for i in range(1,6)])
    return json.dumps(json.dumps(texts,ensure_ascii=False,separators=(',',':')),ensure_ascii=False)


def lines():
    data=[]
    with SOURCE.open('rb') as f:
        files=directory(f)
        for group,translations in ZH.items():
            name=f'Dialogues/en-US/Dialogue.Mods.CalamityMod.DevourerOfGods.{group}.json'
            pages=json.loads(entry(f,files,name).decode('utf-8-sig'))['Pages']
            for page,cn in zip(pages,translations,strict=True):
                text='|'.join(page['Lines'])
                # Only the original directives occurring in these four groups.
                en=re.sub(r'\[(?:Scale|Colors|Shaking)(?:\([^)]*\))?:|\[Pause\([^)]*\)\]|\]', '',text)
                if group=='Phases' and cn.startswith('神！'):
                    en=en.replace('GOD DOES','GOD|DOES')
                if '[' in en: raise ValueError(en)
                data.append([en,cn,int(page.get('TextDelay',2)),int('[Shaking' in text)])
    return json.dumps(json.dumps(data,ensure_ascii=False,separators=(',',':')),ensure_ascii=False)

def intermission():
    """Two short beats from the supplied monologue, followed by Phase 2's retort."""
    from soundpack import REMIX
    with REMIX.open('rb') as f:
        files = directory(f, 'DevourerOfGodsXe02', '1.0', '2026.9.')
        doc = entry(f, files, 'Dialogues/en-US/Dialogue.Mods.DevourerOfGodsXe02.DoGMonologue.json')
    pages = {p['Name']: p['Lines'][0] for p in json.loads(doc.decode('utf-8-sig'))['Pages']}
    text = [[pages['Line1'], '甲壳裂了？刚才我只是在让着你。'],
            [pages['Line4'], '我曾生吞诸神。凭你也想杀我？']]
    return json.dumps(json.dumps(text, ensure_ascii=False, separators=(',', ':')), ensure_ascii=False)
