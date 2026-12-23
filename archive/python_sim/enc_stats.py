import json,sys,os,collections
sys.path.insert(0,'/home/claude/kleinstaaten'); os.chdir('/home/claude/kleinstaaten')
import sim8
n=int(sys.argv[1]); ov=json.loads(sys.argv[2])
params=json.load(open('v7final_0.json'))['params']; params.update(json.load(open(os.environ['PF']))); params.update(ov)
orig=sim8.Game8.run; S=collections.Counter(); RW=collections.Counter(); RA=collections.Counter(); VPrel=[]; GOLD=[]; PA=collections.Counter(); PW=collections.Counter()
def run(self):
    rank=orig(self)
    for k,v in self.stats.items():
        if k.startswith(('hire_','relic_','enc_','beast','ret_','fey','leg','card_','play_','story_','seven','engine','dutch','pretend','haywire','immortal','martyr','opera','burden','faust','alchemy','piper','ecard','weari','campaign','chamber','ws_','policy','enact','law','cabinet','war_rounds','bond','route','reroute','ex_','buy_','lanes','contracts','spec','v3_','est_','griev','adv_','deck_','levelups','settle','sales','abolish','crisis','drift','route_adv','import','war_without','play_Press','play_Sow','play_Trade','play_Embargo','play_Border','play_Miss','play_Dis','play_Land','play_Nation','tier','defect','claims','sink','propaganda','play_Exc','play_Cru','play_Roy','play_Dyn','play_Mil','play_Cul','play_Rev','ws_','tree','node_','cities','city','path_','borrow','default','interest','concession','subsid','desert','truce','full_peace','disputes_exp','b3_','peace','aim_','early_','terms_','white','capitul','war_rounds','dispute_dropped','mob','attrition','initiative','petition','want_','enc_estate','supply_dist','pos_points','quests_','doc_','unrest_','revolt','ultimatum','infamy','stance_','term_','fog_','totalwar','mob_armed','kit_','goal_','exh_','talks','fight_on','draft_','wonder','term_','peace_why','react_','war_reason','stance_','hawks_','talks_','pkg_','est_treaty','diplo_','salad_','ledger_','award','renown_','agitation','revolt','fieldworks','defection','defect2','unrest_','net_','op_','dossier','informers','okhrana','fog_scouted_spy')): S[k]+=v
    for p in self.players:
        for x in set(p.ret)|set(p.relics)|{'node:'+n for n in getattr(p,'nodes_taken',[])}|{'est:'+x for x in getattr(self,'est_set',lambda p:set())(p)}|{u['sp'] for a in self.armies_of(p.pid) for u in a['units'] if u.get('sp')}|{c[2:] for c in self.all_cards(p) if c.startswith('F:') and c[2:] in sim8.ECARDS}: RA[x]+=1
        VPrel.append(p.vp_src['Relics']); GOLD.append(p.gold)
    w=rank[0]
    for p in self.players:
        if hasattr(p,'plan'):
            PA['%s:%s+%s'%p.plan if p.plan[0]!='pure' else 'pure:'+p.plan[1]]+=1; PA['kind:'+p.plan[0]]+=1
    if hasattr(w,'plan'):
        PW['%s:%s+%s'%w.plan if w.plan[0]!='pure' else 'pure:'+w.plan[1]]+=1; PW['kind:'+w.plan[0]]+=1
    for x in set(w.ret)|set(w.relics)|{'node:'+n for n in getattr(w,'nodes_taken',[])}|{'est:'+x for x in getattr(self,'est_set',lambda p:set())(w)}|{u['sp'] for a in self.armies_of(w.pid) for u in a['units'] if u.get('sp')}|{c[2:] for c in self.all_cards(w) if c.startswith('F:') and c[2:] in sim8.ECARDS}: RW[x]+=1
    return rank
sim8.Game8.run=run
r=sim8.summarize(n,params,seed0=int(sys.argv[3]))
for k in ['turns_mean','close_games','win_by_focus','works_share','at_war_frac','disputes','full_wars','win_by_civ']: print(k,r.get(k))
print({k:round(v/n,2) for k,v in sorted(S.items())})
seats=params['n_seats']
print('held at end (per player) / win rate when held at end:')
print({x:(round(RA[x]/(n*seats),2), round(RW[x]/RA[x]*seats/4,2) if RA[x] else None) for x in sorted(RA)})
print('relic VP per player', round(sum(VPrel)/len(VPrel),2))
print('end gold per player', round(sum(GOLD)/len(GOLD),2))

if PA:
    seats=params['n_seats']
    print('plans', {k:(PA[k], round(PW[k]/PA[k]*seats/4,2)) for k in sorted(PA)})
