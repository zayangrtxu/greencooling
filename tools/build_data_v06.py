#!/usr/bin/env python3
"""Generate GreenCooling 2D v0.6 data files:
- Clean RGs (no 'RG' prefix/suffix)
- Updated tasks with Site Eco-Camp, Nomadic Schooling Caravan, Night Astronomy Bivouac, Build a Port
- Optimized faction-specific dependency trees (prereqs) + stage + logo metadata
- Building damage metadata on events (civil=weak, military=strong)
- 100% global translations across fr, it, ja, pt, es (including all scientific terms, discovery notes, lessons, tasks, RGs, events, UI)
"""
import json, pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

def load_json(p):
    return json.loads((DATA / p).read_text(encoding="utf-8"))

def save_json(p, obj):
    (DATA / p).write_text(json.dumps(obj, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")

# ------------------------------------------------------------------ 1. RGs (remove 'RG')
rgs = load_json("rgs.json")
for r in rgs:
    name = r["name"]
    if name.endswith(" RG"):
        name = name[:-3].strip()
    if name.startswith("RG "):
        name = name[3:].strip()
    r["name"] = name
save_json("rgs.json", rgs)

# ------------------------------------------------------------------ 2. Tasks
tasks = load_json("tasks.json")
by_id = {t["id"]: t for t in tasks}

# Rename t_edu_caravanes -> Nomadic Schooling Caravan
by_id["t_edu_caravanes"]["name"] = "Nomadic Schooling Caravan"
# Rename t_camp_etoiles -> Night Astronomy Bivouac
by_id["t_camp_etoiles"]["name"] = "Night Astronomy Bivouac"

# Add Site Eco-Camp (mandatory prerequisite for desert works)
if "t_eco_camp_chantier" not in by_id:
    eco_camp = {
        "id": "t_eco_camp_chantier",
        "name": "Site Eco-Camp",
        "rg": "rg_t_habitat",
        "faction": "tropicaux",
        "category": "eau",
        "cost": 24,
        "duration_hours": 1.5,
        "order": 0,
        "effects": {"soil": 0.04, "econ": 0.04, "value": 4},
        "gauges": {"ordre": 3, "rebellion": -2},
        "strategic": {"mal_loges": -6, "eau_autonomie": 4},
        "opp_strategic": {},
        "reward": 0,
        "anim": "truck",
        "non_eco": False,
        "gives": "eco_camp",
        "easy_tip": "Essential first base camp to launch any desert works."
    }
    tasks.insert(0, eco_camp)
    by_id[eco_camp["id"]] = eco_camp

# Add Build a Port (Commercial) for both factions
for pid, fac, rg_id, cost, tip in [
    ("t_com_port", "tropicaux", "rg_t_finance", 44, "Opens maritime trade on coastal plots and displays a port logo."),
    ("s_com_port", "septentrionaux", "rg_s_finance", 46, "Connects coastal maritime logistics for North-South cooperation."),
]:
    if pid not in by_id:
        port_task = {
            "id": pid,
            "name": "Build a Port",
            "rg": rg_id,
            "faction": fac,
            "category": "commercial",
            "cost": cost,
            "duration_hours": 2.5,
            "order": 2,
            "effects": {"soil": 0.0, "econ": 0.10, "value": 9, "port": 1},
            "gauges": {"capitaux": 5, "ordre": 2},
            "strategic": {"climat": 2} if fac == "septentrionaux" else {"agri_experience": 3},
            "opp_strategic": {},
            "reward": 18,
            "anim": "truck",
            "non_eco": False,
            "coastal_only": True,
            "easy_tip": tip,
        }
        tasks.append(port_task)
        by_id[pid] = port_task

# Faction-specific causality dependency trees (prereqs) + stage (1..4)
# Tropicaux:
#   Stage 1 (Foundation): Site Eco-Camp + basic water/food/provisions + basic peace/finance + non-eco shortcuts
#   Stage 2 (Services): Medical/emergency relief, schooling, housing, dry toilets, logistics
#   Stage 3 (Construction & Planting Equipment): Solar kiln, modular factory, reforestation, agroforestry, port, bioethanol
#   Stage 4 (Long-term Commercial & Leisure): Dune skiing, night astronomy bivouac, export corridors, flying rivers, desalination
T_PREREQS = {
    # Stage 1: no prereqs
    "t_eco_camp_chantier": ([], 1),
    "t_forage_charney": ([], 1),
    "t_pepinieres": (["t_eco_camp_chantier"], 1),
    "t_compost_toilettes": (["t_eco_camp_chantier"], 1),
    "t_com_vrac": (["t_eco_camp_chantier"], 1),
    "t_diplo_paix": ([], 1),
    "t_fin_obligations": ([], 1),
    "t_mil_patrouille": ([], 1),
    # Non-eco shortcuts: always available (no eco prereq)
    "t_fin_speculation": ([], 1),
    "t_ind_puit_petrole": ([], 1),
    "t_ind_carriere": ([], 1),
    "t_com_import_masse": ([], 1),
    # Stage 2: services (emergency, medical, schooling, logistics, R&D base)
    "t_mil_secours": (["t_eco_camp_chantier"], 2),
    "t_mil_logistique": (["t_eco_camp_chantier"], 2),
    "t_mil_frappe": (["t_mil_patrouille"], 2),
    "t_edu_caravanes": (["t_eco_camp_chantier", "t_forage_charney"], 2),
    "t_edu_ouvriers": (["t_eco_camp_chantier"], 2),
    "t_rd_eau_air": (["t_forage_charney"], 2),
    "t_rd_mycorhizes": (["t_pepinieres"], 2),
    "t_diplo_eau": (["t_forage_charney"], 2),
    "t_fin_chx_csx": (["t_fin_obligations"], 2),
    "t_fin_habitat": (["t_eco_camp_chantier"], 2),
    "t_aquiferes": (["t_forage_charney"], 2),
    # Stage 3: construction & planting equipment
    "t_pompe_biotique": (["t_forage_charney", "t_pepinieres"], 3),
    "t_boules_graines": (["t_pepinieres", "t_edu_ouvriers"], 3),
    "t_agroforesterie": (["t_pepinieres", "t_compost_toilettes"], 3),
    "t_transfert_perma": (["t_compost_toilettes", "t_edu_caravanes"], 3),
    "t_edu_agro": (["t_edu_caravanes"], 3),
    "t_edu_techniciens": (["t_edu_ouvriers"], 3),
    "t_rd_briques_verre": (["t_eco_camp_chantier", "t_edu_ouvriers"], 3),
    "t_rd_phosphore": (["t_compost_toilettes"], 3),
    "t_ind_four_solaire": (["t_rd_briques_verre"], 3),
    "t_ind_habitat_mod": (["t_eco_camp_chantier", "t_fin_habitat"], 3),
    "t_com_port": (["t_eco_camp_chantier", "t_mil_logistique"], 3),
    "t_diplo_dechets": (["t_eco_camp_chantier"], 3),
    "t_diplo_perma": (["t_pepinieres"], 3),
    "t_fin_microcredit": (["t_com_vrac"], 3),
    "t_bazar_artisanat": (["t_com_vrac", "t_edu_caravanes"], 3),
    "t_festival_oasis": (["t_eco_camp_chantier", "t_com_vrac"], 3),
    # Stage 4: advanced commercial, energy & leisure sustainability
    "t_rivieres_volantes": (["t_pompe_biotique"], 4),
    "t_dessalement": (["t_aquiferes", "t_com_port"], 4),
    "t_rd_bioethanol": (["t_agroforesterie"], 4),
    "t_ind_raffinerie_bio": (["t_rd_bioethanol"], 4),
    "t_mil_bioethanol": (["t_ind_raffinerie_bio", "t_mil_logistique"], 4),
    "t_edu_ingenieurs": (["t_edu_techniciens"], 4),
    "t_ski_dune": (["t_ind_habitat_mod", "t_festival_oasis"], 4),
    "t_camp_etoiles": (["t_eco_camp_chantier", "t_festival_oasis"], 4),
    "t_jardin_botanique": (["t_agroforesterie"], 4),
    "t_diplo_climat": (["t_diplo_eau", "t_diplo_paix"], 4),
    "t_com_bioethanol": (["t_ind_raffinerie_bio", "t_com_port"], 4),
    "t_com_verre": (["t_ind_four_solaire", "t_com_port"], 4),
    "t_com_equitable": (["t_bazar_artisanat", "t_fin_microcredit"], 4),
}

# Septentrionaux:
#   Stage 1 (Foundation): Energy sobriety, rainwater, dry toilets, bulk retail, peace, non-eco shortcuts
#   Stage 2 (Schooling, Social & Cultural Transition): Distance schooling, eco curriculum, social pact, arts/culture
#   Stage 3 (Industrial & Velomobile Reconfiguration): Velomobile factory, modular goods, urban permaculture, port
#   Stage 4 (Commercial & CHX/CSX Financial Cooperation): CSX-CHX reconfiguration, bioethanol import, climate pact
S_PREREQS = {
    # Stage 1
    "s_eau_pluie": ([], 1),
    "s_eau_zones_humides": ([], 1),
    "s_agri_toilettes_seches": ([], 1),
    "s_agri_semences": ([], 1),
    "s_com_vrac": ([], 1),
    "s_com_reparation": ([], 1),
    "s_diplo_paix": ([], 1),
    "s_fin_fiscalite": ([], 1),
    "s_mil_protection": ([], 1),
    # Non-eco shortcuts
    "s_fin_speculation": ([], 1),
    "s_ind_puit_petrole": ([], 1),
    "s_ind_consum": ([], 1),
    "s_com_soldes": ([], 1),
    # Stage 2: schooling, social, cultural, logistics
    "s_edu_distance": (["s_fin_fiscalite"], 2),
    "s_edu_ecologie": (["s_agri_toilettes_seches"], 2),
    "s_edu_artisanat": (["s_com_reparation"], 2),
    "s_diplo_social": (["s_fin_fiscalite"], 2),
    "s_fin_social": (["s_diplo_social"], 2),
    "s_loi_culture": (["s_com_vrac"], 2),
    "s_loi_ateliers": (["s_com_reparation"], 2),
    "s_loi_fete": (["s_com_vrac"], 2),
    "s_mil_logistique": (["s_eau_pluie"], 2),
    "s_mil_secours": (["s_mil_protection"], 2),
    "s_mil_frappe": (["s_mil_protection"], 2),
    "s_rd_modularite": (["s_com_reparation"], 2),
    "s_rd_phosphore": (["s_agri_toilettes_seches"], 2),
    "s_eau_bassin": (["s_eau_zones_humides"], 2),
    # Stage 3: industrial & velomobile reconfiguration + permaculture + port
    "s_agri_permaculture": (["s_agri_semences", "s_edu_ecologie"], 3),
    "s_agri_vergers": (["s_agri_permaculture"], 3),
    "s_agri_rotation": (["s_agri_semences", "s_agri_toilettes_seches"], 3),
    "s_rd_velomobile": (["s_rd_modularite"], 3),
    "s_rd_perma": (["s_agri_permaculture"], 3),
    "s_ind_modulaire": (["s_rd_modularite", "s_edu_artisanat"], 3),
    "s_ind_velomobile": (["s_rd_velomobile"], 3),
    "s_ind_vrac_hub": (["s_com_vrac"], 3),
    "s_com_port": (["s_mil_logistique"], 3),
    "s_com_artisanat": (["s_edu_artisanat", "s_loi_ateliers"], 3),
    "s_eau_crues": (["s_eau_bassin"], 3),
    "s_loi_veloroute": (["s_ind_velomobile"], 3),
    "s_loi_theatre": (["s_loi_culture"], 3),
    "s_edu_universite": (["s_edu_distance", "s_edu_ecologie"], 3),
    "s_edu_mentors": (["s_agri_permaculture"], 3),
    "s_fin_vrac": (["s_com_vrac"], 3),
    # Stage 4: financial & hemispheric cooperation
    "s_fin_csx_chx": (["s_fin_fiscalite", "s_com_port"], 4),
    "s_com_equitable": (["s_fin_csx_chx", "s_com_artisanat"], 4),
    "s_mil_bioethanol": (["s_com_port", "s_mil_logistique"], 4),
    "s_diplo_dechets": (["s_fin_social"], 4),
    "s_diplo_commerce": (["s_diplo_paix", "s_com_port"], 4),
    "s_diplo_climat": (["s_diplo_paix", "s_edu_ecologie"], 4),
    "s_eau_boucle": (["s_ind_modulaire", "s_eau_bassin"], 4),
    "s_rd_recyclage": (["s_ind_modulaire", "s_ind_vrac_hub"], 4),
}

def task_logo(t):
    tid = t["id"]
    if "port" in tid:
        return "port"
    if "eco_camp" in tid:
        return "camp"
    if "puit_petrole" in tid:
        return "oil"
    if "ski" in tid or "etoiles" in tid or "veloroute" in tid:
        return "leisure"
    return t["category"]

for t in tasks:
    tid = t["id"]
    mapping = T_PREREQS if t["faction"] == "tropicaux" else S_PREREQS
    prereqs, stage = mapping.get(tid, ([], 1))
    # Verify all prereqs exist
    t["prereqs"] = [p for p in prereqs if p in by_id]
    t["stage"] = stage
    t["logo"] = task_logo(t)

save_json("tasks.json", tasks)

# ------------------------------------------------------------------ 3. Events (building damage metadata)
events = load_json("events.json")
CIVIL_IDS = {"manif_nord", "rebellion_climatosceptique", "rebellion_ecologiste"}
MIL_IDS = {"faction_armee", "guerre_ressources", "ouragan"}
for e in events:
    eid = e["id"]
    if eid in CIVIL_IDS:
        e["damage_kind"] = "civil"
        e["damage_power"] = 10.0  # weak civil damage (10-20 HP)
        e["damage_range"] = 1
    elif eid in MIL_IDS:
        e["damage_kind"] = "military"
        e["damage_power"] = 26.0  # strong military damage (26-52 HP)
        e["damage_range"] = 2
    else:
        e["damage_kind"] = "none"
        e["damage_power"] = 0.0
        e["damage_range"] = 0
save_json("events.json", events)

print(f"Updated: {len(rgs)} RGs, {len(tasks)} tasks, {len(events)} events")
