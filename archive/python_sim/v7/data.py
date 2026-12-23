"""Static tables for the v0.7 card-driven ruleset (Twilight of the Old World)."""

# ---------------------------------------------------------------- regions
RTYPES = {
    'City': ['Market Town', 'University Town', 'Garrison Town', 'Old Mint', 'Railway Hub', 'Fortress City'],
    'Farmland': ['Breadbasket', 'Noble Estates', 'Vineyard Hills', 'Horse Plains', 'Poor Farm', 'Spa Town', 'Tea Hills'],
    'Coal': ['Coal Valley', 'Ironworks', 'Arsenal Town'],
    'Oil': ['Oil Seep', 'Oil Seep', 'Forest March'],
    'Port': ['Hanseatic Harbor', 'Fishing Coast', 'Naval Base', 'Canal Junction'],
    'Cathedral': ['Pilgrim Shrine', 'Cathedral City', 'Monastery Valley'],
    'Spice': ['Spice Coast', 'Tea Hills', 'Rubber Forest'],
}
WILD_EXTRA = ['Forest March', 'Mountain Pass', 'Wild Moor', 'Old Castle']
TAG = {'Market Town': 'Mercantile', 'University Town': 'Academic', 'Garrison Town': 'Martial', 'Old Mint': 'Mercantile',
       'Railway Hub': 'Industrial', 'Fortress City': 'Martial', 'Breadbasket': 'Rural', 'Noble Estates': 'Rural',
       'Vineyard Hills': 'Rural', 'Horse Plains': 'Martial', 'Poor Farm': 'Rural', 'Spa Town': 'Rural',
       'Coal Valley': 'Industrial', 'Ironworks': 'Industrial', 'Arsenal Town': 'Martial', 'Oil Seep': 'Industrial',
       'Forest March': 'Frontier', 'Hanseatic Harbor': 'Maritime', 'Fishing Coast': 'Maritime', 'Naval Base': 'Maritime',
       'Canal Junction': 'Mercantile', 'Pilgrim Shrine': 'Pious', 'Cathedral City': 'Pious', 'Monastery Valley': 'Pious',
       'Mountain Pass': 'Frontier', 'Wild Moor': 'Frontier', 'Old Castle': 'Frontier', 'Residenz': 'Capital',
       'Spice Coast': 'Maritime', 'Tea Hills': 'Rural', 'Rubber Forest': 'Frontier'}

# the good each region type produces (None: no good)
GOOD = {'Breadbasket': 'Grain', 'Noble Estates': 'Grain', 'Vineyard Hills': 'Wine', 'Horse Plains': 'Grain', 'Poor Farm': 'Grain',
        'Spa Town': None, 'Tea Hills': 'Tea', 'Coal Valley': 'Coal', 'Ironworks': 'Steel', 'Arsenal Town': 'Steel',
        'Oil Seep': 'Oil', 'Railway Hub': 'Steel', 'Forest March': 'Timber', 'Mountain Pass': 'Timber', 'Wild Moor': 'Aether',
        'Old Castle': 'Aether', 'Rubber Forest': 'Rubber', 'Market Town': 'Cloth', 'Old Mint': 'Cloth', 'Canal Junction': 'Cloth',
        'Hanseatic Harbor': 'Cloth', 'Fishing Coast': 'Grain', 'Naval Base': None, 'Spice Coast': 'Spice',
        'University Town': None, 'Garrison Town': None, 'Fortress City': None, 'Pilgrim Shrine': None, 'Cathedral City': None,
        'Monastery Valley': 'Grain', 'Residenz': 'Grain'}
CATEGORY = {'Grain': ('Provisions',), 'Tea': ('Luxuries',), 'Wine': ('Luxuries',), 'Coal': ('Fuel', 'Materiel'), 'Steel': ('Materiel',),
            'Oil': ('Fuel',), 'Timber': ('Materiel',), 'Aether': ('Aether',), 'Rubber': ('Materiel',), 'Cloth': ('Luxuries',),
            'Spice': ('Provisions', 'Luxuries')}
PRICE = {'Grain': 3, 'Tea': 4, 'Wine': 4, 'Coal': 4, 'Steel': 4, 'Oil': 5, 'Timber': 3, 'Aether': 6, 'Rubber': 4, 'Cloth': 4, 'Spice': 6}
CULTURAL = {'University Town', 'Pilgrim Shrine', 'Cathedral City', 'Monastery Valley', 'Old Castle', 'Vineyard Hills', 'Spa Town', 'Residenz'}
PORTISH = {'Hanseatic Harbor', 'Fishing Coast', 'Naval Base', 'Canal Junction', 'Spice Coast'}
SELLABLE = {'Breadbasket', 'Vineyard Hills', 'Tea Hills', 'Coal Valley', 'Spice Coast', 'Market Town', 'Old Mint', 'Oil Seep', 'Rubber Forest'}

# region signature effects: (kind, amount)
SIG = {'Market Town': ('gold', 3), 'University Town': ('draw', 2), 'Garrison Town': ('unit', 'Conscripts'), 'Old Mint': ('gold', 3),
       'Railway Hub': ('recall', 0), 'Fortress City': ('unit', 'Grenadiers'), 'Breadbasket': ('sell', 2), 'Noble Estates': ('renown', 1),
       'Vineyard Hills': ('gold_rel', 2), 'Horse Plains': ('unit', 'Uhlans'), 'Poor Farm': ('works', 2), 'Spa Town': ('calm', 2),
       'Coal Valley': ('sell', 2), 'Ironworks': ('unit', 'Artillery'), 'Arsenal Town': ('unit', 'Artillery'), 'Oil Seep': ('gold', 2),
       'Forest March': ('unit', 'Jager'), 'Mountain Pass': ('unit', 'Jager'), 'Wild Moor': ('settle', 0), 'Old Castle': ('renown', 1),
       'Hanseatic Harbor': ('route', 0), 'Fishing Coast': ('calm', 1), 'Naval Base': ('gold', 2), 'Canal Junction': ('route', 0),
       'Spice Coast': ('sell', 2), 'Tea Hills': ('sell', 1), 'Rubber Forest': ('gold', 2), 'Pilgrim Shrine': ('renown', 1),
       'Cathedral City': ('purge', 1), 'Monastery Valley': ('draw', 1), 'Residenz': ('gold', 2)}

TAG_ESTATES = {'Rural': ('Nobility', 'Workers', 'Crown'), 'Industrial': ('Industrialists', 'Workers', 'Merchants'),
               'Mercantile': ('Merchants', 'Crown'), 'Maritime': ('Admiralty', 'Merchants'), 'Pious': ('Clergy', 'Crown'),
               'Academic': ('Academy', 'Crown'), 'Martial': ('Army', 'Nobility'), 'Frontier': ('Nobility', 'Army', 'Workers'),
               'Capital': ('Crown', 'Chancery')}

# ---------------------------------------------------------------- units
UNITS = {'Levy': 1, 'Conscripts': 3, 'Jager': 3, 'Uhlans': 3, 'Artillery': 4, 'Grenadiers': 5, 'Cuirassiers': 5,
         'Battle Wizards': 4, 'Landship': 10}
UNIT_NEEDS = {'Artillery': 'Materiel', 'Grenadiers': 'Provisions', 'Cuirassiers': 'Provisions', 'Battle Wizards': 'Aether',
              'Landship': 'Fuel'}
ARMY_CAP = 8

# ---------------------------------------------------------------- nations: an eclectic bundle of layers
NATIONS = {
    'Kesselmark': dict(estates=('Crown', 'Industrialists', 'Workers', 'Army', 'Merchants'), favoured=('works', 'arcane', 'cycle'), unique='foundry',
                       sig='Gun Foundry', perks=('ind_levelup', 'foundry_supply'), tags=('Industrial',)),
    'Vantaro': dict(estates=('Merchants', 'Admiralty', 'Crown', 'Academy', 'Clergy'), favoured=('gold', 'spies', 'cycle'), unique='counting_house',
                    sig='Bank of Vantaro', perks=(), tags=('Mercantile',)),
    'Ambara': dict(estates=('Clergy', 'Nobility', 'Crown', 'Merchants', 'Army'), favoured=('renown', 'order', 'military'), unique=None,
                   sig='Highland Synod', perks=('fastness', 'ascetic', 'caravans'), tags=('Pious',)),
    'Kaisen': dict(estates=('Crown', 'Army', 'Nobility', 'Clergy', 'Industrialists'), favoured=('military', 'works', 'renown'), unique=None,
                   sig="Daimyo's Call", perks=('grenadiers', 'navy', 'fastness'), tags=()),
    'Qolla': dict(estates=('Workers', 'Industrialists', 'Army', 'Academy', 'Clergy'), favoured=('works', 'gold', 'goods'), unique=None,
                  sig='Silver Mountain', perks=('silver', 'caravans'), tags=('Industrial', 'Frontier')),
    'Vellaine': dict(estates=('Crown', 'Nobility', 'Clergy', 'Merchants', 'Chancery'), favoured=('renown', 'goods', 'spies'), unique='chancery_desk',
                     sig='Grand Cru', perks=('festivals',), tags=('Rural',)),
    'Albis': dict(estates=('Merchants', 'Army', 'Academy', 'Workers', 'Clergy'), favoured=('gold', 'military', 'cycle'), unique=None,
                  sig='Free Companies', perks=('neutrality', 'free_legends'), tags=()),
    'Hanlin': dict(estates=('Crown', 'Academy', 'Industrialists', 'Merchants', 'Chancery'), favoured=('draw', 'arcane', 'spies'), unique='chancery_desk',
                   sig='Imperial Examination', perks=('scholars',), tags=('Academic',)),
    'Tavaru': dict(estates=('Admiralty', 'Merchants', 'Clergy', 'Crown', 'Academy'), favoured=('draw', 'arcane', 'goods'), unique='star_pilot',
                   sig='Star Compass', perks=('voyages',), tags=('Maritime',)),
    'Zaporova': dict(estates=('Army', 'Nobility', 'Workers', 'Clergy', 'Merchants'), favoured=('military', 'works', 'order'), unique=None,
                     sig='Free Steppe', perks=('settlers', 'caravans'), tags=('Frontier',)),
    'Pashar': dict(estates=('Crown', 'Clergy', 'Chancery', 'Nobility', 'Army'), favoured=('renown', 'spies', 'gold'), unique='chancery_desk',
                   sig='Imperial Firman', perks=(), tags=()),
    'Novgara': dict(estates=('Merchants', 'Workers', 'Clergy', 'Academy', 'Admiralty'), favoured=('order', 'gold', 'goods'), unique='veche',
                    sig='Veche Bell', perks=(), tags=('Mercantile',)),
    'Morwen': dict(estates=('Admiralty', 'Merchants', 'Crown', 'Nobility', 'Workers'), favoured=('goods', 'gold', 'military'), unique=None,
                   sig='Admiralty Order', perks=('navy',), tags=('Maritime',)),
    'Zanjar': dict(estates=('Merchants', 'Admiralty', 'Crown', 'Clergy', 'Academy'), favoured=('goods', 'draw', 'gold'), unique='monsoon_wharf',
                   sig='Monsoon Fleet', perks=('sea_yield',), tags=('Maritime',)),
    'Tarkhan': dict(estates=('Army', 'Nobility', 'Crown', 'Clergy', 'Merchants'), favoured=('military', 'renown', 'works'), unique='horse_fair',
                    sig='Kurultai', perks=('cavalry',), tags=()),
    'Columbra': dict(estates=('Industrialists', 'Academy', 'Merchants', 'Workers', 'Army'), favoured=('works', 'cycle', 'arcane'), unique=None,
                     sig='Golden Spike', perks=('rails',), tags=('Industrial',)),
}

# ---------------------------------------------------------------- enhancements (one system)
# family -> (common, uncommon, rare) effects; each effect is a dict of keys applied when the card is played
ENH = {
    'works':    ({'works': 1}, {'works': 2}, {'works': 3}),
    'gold':     ({'gold': 1}, {'gold': 2}, {'gold': 3}),
    'goods':    ({'route_yield': 1}, {'second_cat': 1}, {'second_cat': 1, 'route_yield': 1}),
    'draw':     ({'prepare': 1}, {'draw': 1}, {'draw': 2}),
    'cycle':    ({'cycle': 1}, {'cycle': 2}, {'recall': 1, 'draw': 1}),
    'spies':    ({'spies': 1}, {'spies': 2}, {'spies': 3}),
    'renown':   (None, {'renown': 1}, {'renown': 2}),
    'order':    ({'calm': 1}, {'calm': 2}, {'purge': 1}),
    'military': ({'entrench': 1, 'gold': 1}, {'free_callup': 1, 'works': 1}, {'entrench': 2, 'unit_disc': 1, 'renown': 1}),
    'intrigue': (None, {'intrigue': 1}, {'intrigue': 2, 'extra_option': 1}),
    'patronage': (None, {'patronage': 1}, {'patronage': 2}),
    'arcane':   ({'calm': 1, 'works': 1}, {'draw': 1, 'gold': 1}, {'energy': 1}),
    'free':     (None, None, {'free': 1}),
    'surge':    (None, None, {'energy': 1}),
    # unique families (only their nation can draft them)
    'foundry':        ({'works': 2}, {'works': 2, 'war_unit': 'Artillery'}, {'works': 3, 'war_unit': 'Artillery'}),
    'counting_house': ({'gold': 2}, {'gold': 2, 'gold_per_route': 1}, {'gold': 3, 'gold_per_route': 1}),
    'monsoon_wharf':  ({'route_yield': 1}, {'route_yield': 1, 'draw': 1}, {'route_yield': 2, 'draw': 1}),
    'horse_fair':     ({'unit': 'Uhlans'}, {'unit': 'Uhlans', 'renown': 1}, {'unit': 'Cuirassiers', 'renown': 1}),
    'chancery_desk':  ({'spies': 2}, {'spies': 2, 'intrigue': 1}, {'spies': 3, 'intrigue': 2}),
    'star_pilot':     ({'prepare': 1}, {'expedition_free': 1, 'draw': 1}, {'expedition_free': 1, 'draw': 2}),
    'veche':          ({'calm': 2}, {'calm': 2, 'gold': 1}, {'purge': 1, 'calm': 2}),
}
UNIQUE = {'foundry', 'counting_house', 'monsoon_wharf', 'horse_fair', 'chancery_desk', 'star_pilot', 'veche'}
# which families a region type tends to offer
REGION_FAMILIES = {
    'Mercantile': ('gold', 'cycle', 'spies', 'draw', 'goods', 'intrigue'),
    'Maritime': ('goods', 'spies', 'cycle', 'gold', 'intrigue'),
    'Industrial': ('works', 'goods', 'military', 'gold'),
    'Rural': ('works', 'order', 'goods', 'renown'),
    'Pious': ('renown', 'order', 'patronage', 'draw'),
    'Academic': ('arcane', 'draw', 'spies', 'patronage', 'intrigue'),
    'Martial': ('military', 'works', 'order'),
    'Frontier': ('military', 'works', 'spies', 'intrigue'),
    'Capital': ('works', 'gold', 'draw', 'spies', 'order', 'renown'),
}
RARITY = (0.62, 0.32, 0.06)

# ---------------------------------------------------------------- issues
# retain: stays in hand; cost: energy to play it away (None = can't be played)
ISSUES = {
    'War Weariness': dict(retain=False), 'Nationalist Surge': dict(retain=True), 'Bread Riots': dict(retain=False),
    'Strike': dict(retain=False), 'Scandal': dict(retain=False), 'Agitators': dict(retain=False), 'Debt Due': dict(retain=True),
    'Mobilization': dict(retain=False), 'Mutiny': dict(retain=False), 'Miscast': dict(retain=False), 'Fey Debt': dict(retain=False),
}
ESTATE_ISSUE = {'Workers': 'Strike', 'Merchants': 'Bread Riots', 'Clergy': 'Scandal', 'Army': 'Mutiny', 'Nobility': 'Nationalist Surge',
                'Crown': 'Scandal', 'Industrialists': 'Strike', 'Academy': 'Miscast', 'Admiralty': 'Mutiny', 'Chancery': 'Scandal'}

# ---------------------------------------------------------------- estate cards (offered when an estate is pleased)
ESTATE_CARDS = {
    'Crown': ['Royal Decree', 'Court Festival', 'Envoys'],
    'Clergy': ['Sermon', 'Charity', 'Missionaries'],
    'Nobility': ['Levy of the Lords', 'Hunting Party', 'Land Grant'],
    'Merchants': ['Trade Fair', 'Charter', 'Invest Abroad', 'Smuggled Cargo'],
    'Industrialists': ['Factory Act', 'Rail Bonds', 'Foundry Contract'],
    'Workers': ['Union Pact', 'Overtime', 'Charity'],
    'Academy': ['Lecture Circuit', 'Expedition Grant', 'Wizard College', 'Transmutation'],
    'Army': ['Drill', 'Forced March', 'Call-up', 'Requisition'],
    'Admiralty': ['Naval Patrol', 'Survey Ship', 'Charter'],
    'Chancery': ['Informers', 'Black Chamber', 'Secret Police'],
}
# card -> (energy cost, effect dict)
CARDS = {
    'Ministry': (1, {'gold': 2, 'works': 1}),
    'Call-up': (1, {'callup': 1}),
    'Royal Decree': (1, {'works': 3, 'calm': 1}),
    'Court Festival': (1, {'renown': 2, 'gold': -2, 'est': ('Crown', 1)}),
    'Envoys': (1, {'envoy': 2}),
    'Sermon': (1, {'purge': 1, 'est': ('Clergy', 1)}),
    'Charity': (1, {'calm': 2, 'gold': -1}),
    'Missionaries': (1, {'court': 1}),
    'Levy of the Lords': (1, {'unit2': 'Levy'}),
    'Hunting Party': (1, {'renown': 1, 'envoy': 1}),
    'Land Grant': (1, {'settle': 1}),
    'Trade Fair': (1, {'gold': 4}),
    'Charter': (1, {'route': 1}),
    'Invest Abroad': (1, {'invest': 1}),
    'Factory Act': (1, {'works': 4}),
    'Rail Bonds': (1, {'rail': 1}),
    'Foundry Contract': (1, {'works': 2, 'unit': 'Artillery'}),
    'Union Pact': (1, {'works': 2, 'cure': 'Strike', 'est': ('Workers', 1)}),
    'Overtime': (0, {'works': 2, 'est': ('Workers', -0.5)}),
    'Lecture Circuit': (1, {'draw': 2}),
    'Expedition Grant': (1, {'expedition': 1}),
    'Wizard College': (1, {'college': 1}),
    'Drill': (1, {'drill': 1}),
    'Forced March': (1, {'campaign': 1}),
    'Naval Patrol': (1, {'gold': 2, 'spies': 1}),
    'Survey Ship': (1, {'expedition': 1, 'draw': 1}),
    'Informers': (1, {'spies': 2}),
    'Black Chamber': (0, {'spies': 1, 'draw': 1}),
    'Secret Police': (1, {'purge': 1, 'security': 1}),
    # encounter finds (Exhaust)
    'Lost Library': (0, {'draw': 3, 'exhaust': 1}),
    # substitutes: one round only, situational, never a standing supply
    'Smuggled Cargo': (1, {'subs': 1, 'gold': -2}),
    'Transmutation': (1, {'transmute': 1}),
    'Requisition': (0, {'requisition': 2}),
    'Cargo Hold': (0, {'subs': 2, 'exhaust': 1}),
    "Alchemist's Gold": (0, {'gold': 5, 'exhaust': 1}),
    'Old Map': (0, {'expedition': 1, 'exhaust': 1}),
    'Mercenary Band': (1, {'unit2': 'Jager', 'exhaust': 1}),
    'Folded Hour': (0, {'energy': 1, 'exhaust': 1}),
}
SIGNATURE = {  # nation signature cards (cost 1)
    'Gun Foundry': {'war_unit': 'Artillery', 'works': 3, 'peace_gold': 1}, 'Bank of Vantaro': {'gold': 2, 'gold_per_route': 1},
    'Highland Synod': {'renown': 1, 'gold': 3, 'calm': 1, 'est': ('Clergy', 1)}, "Daimyo's Call": {'war_unit': 'Conscripts', 'peace_unit': 'Levy', 'peace_gold': 2, 'renown': 1},
    'Silver Mountain': {'gold': 4, 'works': 1}, 'Grand Cru': {'sell_best': 2, 'renown': 1}, 'Free Companies': {'war_unit': 'Jager', 'peace_gold': 4},
    'Imperial Examination': {'draw': 2, 'est_low': 1, 'gold': 1, 'spies': 1}, 'Star Compass': {'expedition': 1}, 'Free Steppe': {'settle': 1, 'renown': 1, 'unit': 'Uhlans', 'works': 2},
    'Imperial Firman': {'gold': 1, 'renown': 1, 'envoy': 1}, 'Veche Bell': {'calm': 9, 'gold': 2}, 'Admiralty Order': {'gold': 4, 'spies': 1},
    'Monsoon Fleet': {'gold': 2, 'gold_per_route': 1}, 'Kurultai': {'war_unit': 'Uhlans', 'peace_gold': 2}, 'Golden Spike': {'rail': 1, 'works': 2, 'levelup': 1},
}

# ---------------------------------------------------------------- wonders, awards
WONDERS = [('Cloud Dreadnought', 16, 'Fuel'), ('Aether Telegraph', 12, 'Materiel'), ('Grand Difference Engine', 16, 'Materiel'),
           ('Clockwork Legion', 14, 'Fuel'), ('Sky Lighthouse', 12, 'Luxuries'), ("Philosopher's Foundry", 16, 'Materiel'),
           ('Great Orrery', 12, 'Luxuries'), ('Mirror of the Fey Court', 12, 'Luxuries')]
AWARDS = {'Colonial Empire': [3, 2, 1], 'Greatest Dominion': [3, 2, 1], 'Grand Army': [3, 2, 2, 1], 'Glory': [4, 2, 1],
          'Conquests': [4, 2, 1], 'Workshop of the World': [4, 2, 1], 'Grand Towns': [4, 2, 1], 'Patron of the Arts': [4, 2, 1],
          'Contented Realm': [3, 2, 2, 1], 'Merchant Princes': [4, 2, 1], 'Long Peace': [4, 2], 'Kingmaker': [4, 2],
          "Explorers' Society": [3, 1], 'Curiosities': [4, 2], 'Aether Monopoly': [5, 2], 'Spymaster': [4, 2, 1]}
FOCI = ('build', 'explore', 'trade', 'war')

# ---------------------------------------------------------------- regional wants (v0.7c)
# each region wants one good, drawn from its tag's list; big, varied empires want many different things
WANTS = {'Rural': ('Cloth', 'Wine', 'Tea', 'Timber'), 'Industrial': ('Coal', 'Oil', 'Grain', 'Timber'),
         'Mercantile': ('Spice', 'Tea', 'Wine', 'Steel'), 'Maritime': ('Timber', 'Grain', 'Rubber', 'Steel'),
         'Pious': ('Wine', 'Grain', 'Spice'), 'Academic': ('Aether', 'Tea', 'Cloth'), 'Martial': ('Grain', 'Steel', 'Oil'),
         'Frontier': ('Grain', 'Steel', 'Cloth'), 'Capital': ('Spice', 'Wine', 'Cloth', 'Tea')}

# v0.7d: demand surfaces through development. Tier-1 land wants nothing; each level, City and improvement adds a want,
# and every uncommon or rare enhancement needs an input good or it lies dormant.
IMP_WANT = {'College': 'Aether', 'Port': 'Timber', 'Fort': 'Steel', 'Rail': 'Coal'}
ENH_INPUT = {'works': 'Coal', 'military': 'Steel', 'arcane': 'Aether', 'draw': 'Tea', 'renown': 'Wine', 'gold': 'Cloth',
             'order': 'Grain', 'intrigue': 'Spice', 'patronage': 'Wine', 'free': 'Aether', 'surge': 'Coal', 'goods': 'Timber',
             'cycle': 'Oil', 'spies': 'Spice'}

# v0.7e: estates carry the luxury and staple demand; regions only want inputs for their improvements and enhancements
ESTATE_WANTS = {'Crown': ('Cloth', 'Spice', 'Wine'), 'Clergy': ('Wine', 'Grain', 'Spice'), 'Nobility': ('Wine', 'Tea', 'Cloth'),
                'Merchants': ('Spice', 'Tea', 'Cloth'), 'Industrialists': ('Coal', 'Steel', 'Oil'), 'Workers': ('Grain', 'Cloth', 'Tea'),
                'Academy': ('Aether', 'Tea', 'Oil'), 'Army': ('Steel', 'Grain', 'Oil'), 'Admiralty': ('Timber', 'Steel', 'Rubber'),
                'Chancery': ('Spice', 'Tea', 'Aether')}

# v0.7g: recruits consume one unit of a specific good (an active spend from the stockpile)
UNIT_GOOD = {'Artillery': ('Steel',), 'Battle Wizards': ('Aether',), 'Landship': ('Oil', 'Coal'), 'Grenadiers': ('Grain', 'Spice'),
             'Cuirassiers': ('Grain', 'Spice')}
# improvements consume a good when built (else 2 more Works)
BUILD_GOOD = {'fort': ('Steel', 'Timber'), 'port': ('Timber',), 'college': ('Aether', 'Tea'), 'rail': ('Steel', 'Coal'), 'city': ('Timber', 'Steel')}

# ================================================================ v0.7h
# Coal and Oil merge into one good, Fuel. Oil seeps still need drilling (no output until tier 2).
# Aether is no longer a good: magic lives in hidden circles of magic users (see CIRCLES).
def _fold(x):
    return {'Coal': 'Fuel', 'Oil': 'Fuel', 'Aether': None}.get(x, x)
for _k, _v in list(GOOD.items()): GOOD[_k] = _fold(_v)
GOOD['Wild Moor'] = 'Fuel'          # peat
GOOD['Old Castle'] = None
for _d in (CATEGORY, PRICE):
    for _k in ('Coal', 'Oil', 'Aether'): _d.pop(_k, None)
CATEGORY['Fuel'] = ('Fuel', 'Materiel'); PRICE['Fuel'] = 4
def _fl(t):
    out = []
    for x in t:
        y = _fold(x) or 'Wine'
        if y not in out: out.append(y)
    return tuple(out)
for _d in (WANTS, ESTATE_WANTS):
    for _k in _d: _d[_k] = _fl(_d[_k])
IMP_WANT.pop('College', None); IMP_WANT['Rail'] = 'Fuel'
for _k, _v in list(ENH_INPUT.items()): ENH_INPUT[_k] = _fold(_v)
ENH_INPUT['arcane'] = None; ENH_INPUT['free'] = None; ENH_INPUT['storage'] = None
UNIT_GOOD.pop('Battle Wizards', None); UNIT_GOOD['Landship'] = ('Fuel',)
BUILD_GOOD.pop('college', None); BUILD_GOOD['rail'] = ('Steel', 'Fuel')
AWARDS['Arcane Patronage'] = AWARDS.pop('Aether Monopoly')
ESTATE_CARDS['Academy'] = ['Lecture Circuit', 'Expedition Grant', 'Occult Inquiry', 'Translation of Grimoires']
CARDS.pop('Wizard College', None); CARDS.pop('Transmutation', None)
CARDS['Occult Inquiry'] = (1, {'seek_circle': 1})
CARDS['Translation of Grimoires'] = (1, {'draw': 1, 'seek_circle': 1})
ISSUES['Hex'] = dict(retain=False)

# ---------------------------------------------------------------- warehousing
# Each good stores up to 4; anything beyond overflows (sold off at a loss or lost) after the market.
# Raised by policies (permanent, enacted once), temporary cards, and the storage enhancement family.
ENH['storage'] = ({'store': 1}, {'store': 2}, {'store_all': 1})
for _t in ('Mercantile', 'Maritime', 'Rural', 'Industrial', 'Capital'):
    REGION_FAMILIES[_t] = tuple(REGION_FAMILIES[_t]) + ('storage',)
POLICIES = {'Bonded Warehouses': {'all': 1}, 'Granary Act': {'Grain': 3}, 'Strategic Reserve': {'Fuel': 2, 'Steel': 2},
            'Colonial Depots': {'Spice': 2, 'Tea': 2, 'Rubber': 2}}
for _n in POLICIES: CARDS[_n] = (1, {'policy': _n, 'exhaust': 1})
CARDS['Rented Barns'] = (0, {'temp_store': 3})
ESTATE_CARDS['Merchants'] = ESTATE_CARDS['Merchants'] + ['Bonded Warehouses', 'Rented Barns']
ESTATE_CARDS['Workers'] = ESTATE_CARDS['Workers'] + ['Granary Act']
ESTATE_CARDS['Crown'] = ESTATE_CARDS['Crown'] + ['Granary Act']
ESTATE_CARDS['Army'] = ESTATE_CARDS['Army'] + ['Strategic Reserve']
ESTATE_CARDS['Admiralty'] = ESTATE_CARDS['Admiralty'] + ['Colonial Depots']

# ---------------------------------------------------------------- magic circles
# Small groups of a handful of magic users, each rooted in one region. Revealed at start (a few), by enhancing or
# developing their region, by expeditions, or by spies. Court them by meeting odd demands; once in their good graces
# (favour 2) they lend their users: a pool like Spies that refills to its size each turn. Users pay for arcane
# enhancements (1 each when played), Battle Wizards (2 to raise), and the circle's own rite (2).
CIRCLES = {
    'Wizard University':          dict(tags=('Academic', 'Capital', 'Mercantile'), size=4, rite='lecture',  demand='gold_renown'),
    "Sorcerer's Tower":           dict(tags=('Martial', 'Frontier'),               size=3, rite='warcraft', demand='morale'),
    'Druid Circle':               dict(tags=('Rural', 'Frontier'),                 size=3, rite='harvest',  demand='wild'),
    "Crow Witches' Coven":        dict(tags=('Rural', 'Frontier', 'Pious'),        size=3, rite='hex',      demand='curse'),
    "Clerics' Order":             dict(tags=('Pious', 'Capital'),                  size=4, rite='cure',     demand='tithe'),
    "Alchemists' Guild":          dict(tags=('Industrial', 'Mercantile'),          size=3, rite='transmute', demand='luxury'),
    "Storm-Callers' Conclave":    dict(tags=('Maritime',),                         size=3, rite='storm',    demand='renown'),
    'Shamanic Council':           dict(tags=('Frontier', 'Rural'),                 size=3, rite='vision',   demand='sacrifice'),
    "Astrologers' Observatory":   dict(tags=('Academic', 'Capital', 'Mercantile'), size=3, rite='foresee',  demand='curse'),
    "Runecarvers' Hall":          dict(tags=('Martial', 'Industrial'),             size=3, rite='ward',     demand='morale'),
    "Hedge-Wizards' Lodge":       dict(tags=('Rural', 'Industrial', 'Maritime'),   size=3, rite='labour',   demand='tithe'),
    'Fey-Touched Grove':          dict(tags=('Rural', 'Frontier'),                 size=4, rite='glamour',  demand='fey'),
    "Bone-Readers of the Moor":   dict(tags=('Frontier',),                         size=3, rite='vision',   demand='sacrifice'),
    "Necromancers' Crypt":        dict(tags=('Frontier', 'Martial', 'Pious'),      size=4, rite='raise',    demand='unrest'),
    "Sisterhood of the Veil":     dict(tags=('Pious', 'Academic'),                 size=3, rite='scry',     demand='renown'),
}
DEMAND_TEXT = {'gold_renown': '4 Gold and 1 Renown', 'morale': 'every army loses 2 morale', 'wild': 'the region may not pass tier 2',
               'curse': 'take a Hex card', 'tithe': '3 Gold', 'luxury': '2 luxury goods', 'renown': '3 Renown',
               'sacrifice': 'a unit walks into the woods', 'fey': 'take a Fey Debt', 'unrest': 'a region turns Restless'}

# ================================================================ v0.7i world-building content
CIRCLES.update({
    'Trigonomancers':            dict(tags=('Academic', 'Martial'), size=3, rite='ballistics', demand='renown'),
    'Gunpowder "Wizards"':       dict(tags=('Industrial', 'Martial'), size=3, rite='blast', demand='tithe'),
    'Liminal Mathematicians':    dict(tags=('Academic', 'Capital'), size=3, rite='liminal', demand='curse'),
    "Assassins' Guild":          dict(tags=('Mercantile', 'Capital', 'Maritime'), size=3, rite='assassinate', demand='contract'),
    'The Syndicate':             dict(tags=('Mercantile', 'Maritime', 'Industrial'), size=4, rite='smuggle', demand='bribe'),
    'Mind Takers':               dict(tags=('Frontier', 'Pious'), size=3, rite='mindtake', demand='unrest'),
    'Birdman Tribe':             dict(tags=('Frontier',), size=3, rite='skyscout', demand='renown'),
})
DEMAND_TEXT.update({'contract': '5 Gold, no questions', 'bribe': '2 Gold and the Merchants\' goodwill'})
MATH_CIRCLES = ('Trigonomancers', 'Liminal Mathematicians', 'Wizard University')

# landmarks: one of each per world, in unclaimed land
LANDMARKS = {
    'The Ancient Wall': 'Counts as a fortress when defended; its holder gains 1 Renown every 3 rounds.',
    'The Hole into the Dark': 'Its holder may Delve (Expedition mode here): relics, the Pentagramaticon, curses, or Mind Takers.',
    'Ruins of the Forgotten Empire': 'Taking it grants 3 Renown and 1 VP (Legacy) and claims on its neighbours.',
    'The Geometric Sealed Door': 'Opened by 3 users of a mathematical circle, or the Pentagramaticon: 3 VP and a rare enhancement.',
    'Kaleidoscopic Refractions': 'Each round its holder gets a random boon (goods, a spare magic user) or a Miscast.',
}

# new cards
CARDS['Mamluk Regiment'] = (1, {'mamluks': 1})                 # two elite riders; if pay ever lapses, they mutiny
CARDS['Giant for Hire'] = (1, {'giant': 1, 'gold': -3})         # eats 2 Grain a round
CARDS['The Mathematics of Artillery'] = (1, {'policy': 'The Mathematics of Artillery', 'exhaust': 1})
CARDS['Hyperbaric Calculus'] = (1, {'policy': 'Hyperbaric Calculus', 'exhaust': 1})
POLICIES['The Mathematics of Artillery'] = {}                  # battles with artillery get +1 edge
POLICIES['Hyperbaric Calculus'] = {'Fuel': 2}                  # campaign fuel halved; Cloud Dreadnought cheaper
ESTATE_CARDS['Army'] = ESTATE_CARDS['Army'] + ['Mamluk Regiment', 'The Mathematics of Artillery']
ESTATE_CARDS['Crown'] = ESTATE_CARDS['Crown'] + ['Mamluk Regiment']
ESTATE_CARDS['Academy'] = ESTATE_CARDS['Academy'] + ['Hyperbaric Calculus', 'The Mathematics of Artillery']
ESTATE_CARDS['Nobility'] = ESTATE_CARDS['Nobility'] + ['Giant for Hire']

# ================================================================ v0.7j integration pass: every card gets a niche
CARDS.update({
    'Trade Fair': (1, {'gold': 2, 'market': 2}),
    'Court Festival': (1, {'renown': 2, 'gold': -2, 'calm': 1, 'est': ('Crown', 1)}),
    'Rail Bonds': (1, {'rail': 1, 'works': 2}),
    'Informers': (1, {'spies': 2, 'draw': 1}),
    'Secret Police': (1, {'purge': 1, 'security': 1, 'calm': 1}),
    'Smuggled Cargo': (1, {'subs': 1, 'gold': -1, 'market': 1}),
    'Lecture Circuit': (1, {'draw': 2, 'prepare': 1}),
    'Drill': (1, {'drill': 1, 'works': 1}),
})
DEMAND_TEXT['renown'] = '2 Renown'

CARDS['Trade Fair'] = (1, {'gold': 3, 'market': 1})
SIGNATURE['Golden Spike'] = {'rail': 1, 'works': 3, 'draw': 1}
SIGNATURE['Monsoon Fleet'] = {'gold': 1, 'gold_per_route': 1}
ENH['star_pilot'] = ({'prepare': 1}, {'prepare': 1, 'gold': 1}, {'draw': 1, 'gold': 1})
# unique families for nations that lacked one
ENH['dojo'] = ({'renown': 1, 'calm': 1}, {'renown': 1, 'works': 2}, {'renown': 2, 'works': 2})
ENH['steppe_fair'] = ({'gold': 1, 'works': 1}, {'gold': 2, 'works': 1}, {'gold': 2, 'works': 2})
ENH['monastery'] = ({'calm': 1, 'gold': 1}, {'purge': 1, 'gold': 1}, {'purge': 1, 'renown': 1, 'gold': 2})
NATIONS['Kaisen']['unique'] = 'dojo'; NATIONS['Zaporova']['unique'] = 'steppe_fair'; NATIONS['Ambara']['unique'] = 'monastery'
UNIQUE |= {'dojo', 'steppe_fair', 'monastery'}
CARDS['Charter'] = (1, {'route_slot': 1, 'route': 1, 'exhaust': 1})     # a royal charter: a permanent extra trade route slot
ESTATE_CARDS['Crown'] = ESTATE_CARDS['Crown'] + ['Charter']
ESTATE_CARDS['Industrialists'] = ESTATE_CARDS['Industrialists'] + ['Charter']
NATIONS['Pashar']['perks'] = ('porte',)
NATIONS['Kaisen']['perks'] = ('grenadiers', 'navy', 'fastness', 'route_slot')
NATIONS['Qolla']['perks'] = ('silver', 'caravans', 'route_slot')

# ================================================================ v0.7k
# --- the Veil: magic turbulence replaces Miscast ---------------------------------------------------
# Every working of magic thins the Veil for everyone. Each use risks a rough card in the caster's deck;
# when the whole world leans on magic, demons breach where it is used most.
ISSUES.pop('Miscast', None)
ISSUES['Magical Incident'] = dict(retain=False)     # at end of turn in hand: the region it struck turns Restless
ISSUES['Demonic Breach'] = dict(retain=True)        # stays in hand; its region is in Unrest until banished
ESTATE_ISSUE['Academy'] = 'Scandal'
LANDMARKS['Kaleidoscopic Refractions'] = 'Each round its holder gets a random boon (goods, a spare magic user) and the Veil thins.'
MAGIC_COST = {'rite': 2, 'arcane': 1, 'wizards': 2, 'door': 2, 'kaleido': 2, 'delve': 3}

# --- spies: fewer, deliberate ----------------------------------------------------------------------
ENH['spies'] = (None, {'spies': 1}, {'spies': 2})
ENH['chancery_desk'] = ({'spies': 1}, {'spies': 1, 'intrigue': 1}, {'spies': 2, 'intrigue': 2})
CARDS['Informers'] = (1, {'spies': 1, 'draw': 1})
CARDS['Black Chamber'] = (0, {'spies': 1})

# --- dead content cut -----------------------------------------------------------------------------
for _t in REGION_FAMILIES: REGION_FAMILIES[_t] = tuple(f for f in REGION_FAMILIES[_t] if f != 'patronage')
for _k, _v in list(GOOD.items()):
    if _v == 'Rubber': GOOD[_k] = 'Timber'
PRICE.pop('Rubber', None); CATEGORY.pop('Rubber', None)
for _d in (WANTS, ESTATE_WANTS):
    for _k in _d: _d[_k] = tuple(x if x != 'Rubber' else 'Wine' for x in _d[_k])
POLICIES.pop('Colonial Depots', None); CARDS.pop('Colonial Depots', None)
CARDS.pop('Court Festival', None); CARDS.pop('Naval Patrol', None)
for _k in ESTATE_CARDS:
    ESTATE_CARDS[_k] = [c for c in ESTATE_CARDS[_k] if c in CARDS]
ESTATE_CARDS['Crown'] = ESTATE_CARDS['Crown'] + ['Envoys']
ESTATE_CARDS['Admiralty'] = ESTATE_CARDS['Admiralty'] + ['Strategic Reserve']
CARDS['Giant for Hire'] = (1, {'giant': 1, 'gold': -2})
POLICIES['Hyperbaric Calculus'] = {'Fuel': 2}       # also: campaign fuel halved, Cloud Dreadnought 6 cheaper
ESTATE_CARDS['Industrialists'] = ESTATE_CARDS['Industrialists'] + ['Hyperbaric Calculus']

# --- nation kits ----------------------------------------------------------------------------------
SIGNATURE['Kurultai'] = {'war_unit': 'Uhlans', 'peace_gold': 1}
NATIONS['Pashar']['perks'] = ('porte', 'caravans', 'route_slot')        # caravanserai roads
NATIONS['Columbra']['perks'] = ('rails', 'caravans')

# --- city-states: what they can offer once relations are warm (6+) ---------------------------------
CS_OFFERS = {'mercantile': ('trade_deal', 'mercenaries', 'quest'), 'kingdom': ('quest', 'trade_deal', 'mercenaries'),
             'militarist': ('mercenaries', 'quest', 'trade_deal')}

# ================================================================ v0.7m: strain replaces War Weariness cards
# How heavily each unit leans on the economy when mobilized. Small professional or conscript forces are light;
# artillery, cavalry, war machines, wizards and beasts are heavy.
UNIT_BURDEN = {'Levy': 0.5, 'Conscripts': 1.0, 'Jager': 1.0, 'Uhlans': 1.3, 'Artillery': 2.0, 'Grenadiers': 1.5,
               'Cuirassiers': 2.0, 'Mamluks': 2.0, 'Battle Wizards': 2.5, 'Landship': 4.0, 'Giant': 3.0, 'Legend': 1.0}
ISSUES.pop('War Weariness', None)

# ================================================================ v0.7n: war measures
# As a war drags on, the nation is offered emergency measures: 1 of 3 every other round, or decline.
# Deeper tiers open with the war's length and the strain on the economy. Each is a choice about what
# kind of nation to become; most leave a bill or an angry estate behind.
WAR_MEASURES = {
    1: ['War Taxes', 'War Bonds', 'Rationing', 'Patriotic Appeal'],                       # war 3+ rounds
    2: ['Seize Private Enterprise', 'Nationalize the Foundries', 'Conscription Act', 'Martial Law'],   # 5+ rounds or strain 4+
    3: ['Forced Labour', 'Total War', 'Melt the Bells', 'Sell the Colonies'],             # 7+ rounds or strain 6+
}
CARDS.update({
    'War Taxes':                (1, {'gold': 4, 'est': ('Merchants', -1), 'est2': ('Workers', -0.5)}),
    'War Bonds':                (0, {'gold': 6, 'bonds': 1, 'exhaust': 1}),            # a Debt Due arrives 4 rounds later
    'Rationing':                (1, {'ration': 1, 'strain': -1.5, 'est': ('Workers', -1)}),
    'Patriotic Appeal':         (1, {'renown': 1, 'strain': -1, 'est': ('Crown', 0.5)}),
    'Seize Private Enterprise': (1, {'seize': 2, 'est': ('Industrialists', -2), 'est2': ('Merchants', -1)}),
    'Nationalize the Foundries':(1, {'policy': 'Nationalized Foundries', 'est': ('Industrialists', -3), 'exhaust': 1}),
    'Conscription Act':         (1, {'policy': 'Conscription Act', 'est': ('Workers', -1.5), 'exhaust': 1}),
    'Martial Law':              (1, {'calm': 3, 'purge': 1, 'est': ('Nobility', -1), 'est2': ('Merchants', -1)}),
    'Forced Labour':            (0, {'works': 6, 'sullen': 1, 'est': ('Workers', -2), 'renown': -1}),
    'Total War':                (1, {'policy': 'Total War', 'exhaust': 1}),
    'Melt the Bells':           (0, {'stock': {'Steel': 3, 'Fuel': 1}, 'est': ('Clergy', -2), 'renown': -2, 'exhaust': 1}),
    'Sell the Colonies':        (0, {'sell_colony': 1, 'exhaust': 1}),
})
POLICIES.update({'Nationalized Foundries': {}, 'Conscription Act': {}, 'Total War': {}})
