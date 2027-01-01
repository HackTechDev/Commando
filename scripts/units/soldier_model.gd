@tool
class_name SoldierModel
extends Node3D
## Modèle 3D procédural d'un opérateur des forces spéciales modernes.
##
## Entièrement construit à partir de primitives (phase prototype, cf. §8) :
## casque balistique avec JVN relevées, cagoule, casque radio, porte-plaques
## avec chargeurs, sac à dos, genouillères, holster de cuisse et carabine avec
## silencieux. Le modèle regarde vers -Z et ses pieds sont à l'origine.
## L'animation (marche, course, postures) est procédurale.

enum Posture { STANDING, CROUCHED, PRONE }
## Coup porté au corps à corps sans couteau.
## Défense au corps à corps : parade (avant-bras ou arme levés) ou esquive
## (pas de côté, buste baissé).
enum DefendMove { PARRY, DODGE }
## Gestes de lancer : couteau (vif, par-dessus l'épaule), grenade lancée
## loin par-dessus l'épaule, grenade lobée à la cuillère (près), petit
## lancer du poignet (caillou).
enum ThrowStyle { KNIFE, OVERHAND, LOB, FLICK }
## Objet tenu pendant un lancer.
enum ThrowObject { KNIFE, GRENADE, SMOKE, PEBBLE, NONE, STUN }
enum StrikeMove { UPPERCUT, FRONT_KICK, ROUNDHOUSE, SIDE_KICK, BUTT_STRIKE, CHOKE, THROAT_CUT, ELBOW, KNEE, JAB_HOOK, SWEEP, HIP_THROW, GROUND_PUNCH, DISARM, HATCHET_CHOP }
enum ArmPose { RIFLE, REACH, PUSH, STRIKE, LIMP, LIMP_PRONE, FREE }
## Corde verticale sous un appareil en vol : glissade vers le sol
## (`FAST_ROPE`) ou montée main après main (`CLIMB`).
enum RopeMove { NONE, FAST_ROPE, CLIMB }
## Travail des mains (`hand_work`) : pose d'une charge, soins.
enum HandWork { NONE, PLANT, HEAL }

# Images clés de l'escalade, par paires (instant 0..1, valeur), calculées pour
# une caisse de 1,2 m sans que les membres ne traversent la caisse ni le sol
# (cf. DECISIONS.md). Montée : accroupi, mains sur le rebord, traction, pied
# droit posé sur le dessus, jambe gauche ramenée, redressement.
const CLIMB_UP_HIPS: Array[float] = [0, 0.92, 0.12, 0.85, 0.26, 0.95, 0.45, 0.801, 0.54, 0.95, 0.62, 0.95, 0.72, 0.95, 0.84, 0.793, 1, 0.92]
const CLIMB_UP_THIGH_L: Array[float] = [0, 0, 0.12, 0.3, 0.26, 0.285, 0.45, 0.271, 0.54, 0.283, 0.62, 0.298, 0.72, 0.419, 0.84, 0.6, 1, 0]
const CLIMB_UP_KNEE_L: Array[float] = [0, 0, 0.12, -0.788, 0.26, -0.869, 0.45, -0.954, 0.54, -1.032, 0.62, -1.107, 0.72, -1.157, 0.84, -1.2, 1, 0]
const CLIMB_UP_THIGH_R: Array[float] = [0, 0, 0.12, 0.3, 0.26, 0.227, 0.45, 0.156, 0.54, 0.723, 0.62, 1.325, 0.72, 0.962, 0.84, 0.6, 1, 0]
const CLIMB_UP_KNEE_R: Array[float] = [0, 0, 0.12, -0.793, 0.26, -1.238, 0.45, -1.678, 0.54, -1.987, 0.62, -1.663, 0.72, -1.431, 0.84, -1.2, 1, 0]
const CLIMB_UP_LEAN: Array[float] = [0, 0, 0.12, -0.181, 0.26, -0.375, 0.45, -0.612, 0.54, -1.1, 0.62, -0.831, 0.72, -0.556, 0.84, -0.277, 1, 0]
const CLIMB_UP_SLING: Array[float] = [0.0, 0.0, 0.14, 1.0, 0.82, 1.0, 1.0, 0.0]
const CLIMB_UP_ARMS: Array[float] = [0.0, ArmPose.RIFLE, 0.2, ArmPose.REACH, 0.45, ArmPose.PUSH, 0.72, ArmPose.PUSH, 0.96, ArmPose.RIFLE]
# Descente (face au vide) : accroupi au bord, saut vers l'avant, réception
# accroupie, redressement.
const CLIMB_DOWN_HIPS: Array[float] = [0, 0.92, 0.25, 0.75, 0.35, 0.762, 0.45, 0.772, 0.6, 0.787, 0.74, 0.8, 1, 0.92]
const CLIMB_DOWN_THIGH: Array[float] = [0, 0, 0.25, 0.6, 0.35, 0.684, 0.45, 0.718, 0.6, 0.756, 0.74, 0.791, 1, 0]
const CLIMB_DOWN_KNEE: Array[float] = [0, 0, 0.25, -1.394, 0.35, -1.271, 0.45, -1.15, 0.6, -1.025, 0.74, -0.9, 1, 0]
const CLIMB_DOWN_LEAN: Array[float] = [0, 0, 0.25, -0.3, 0.35, -0.247, 0.45, -0.188, 0.6, -0.131, 0.74, -0.069, 1, 0]
const CLIMB_DOWN_SLING: Array[float] = [0.0, 0.0, 0.15, 1.0, 0.75, 1.0, 1.0, 0.0]
const CLIMB_DOWN_ARMS: Array[float] = [0.0, ArmPose.RIFLE, 0.22, ArmPose.PUSH, 0.5, ArmPose.REACH, 0.82, ArmPose.RIFLE]
# Saut depuis un mur (descente de plus de 1,5 m) : accroupi au bord (0,18),
# impulsion (0,26), vol jambes groupées, contact (0,62), amorti accroupi
# (0,72), redressement. Hauteurs de bassin calculées pour garder les pieds
# sous le bassin, au sol hors du vol (cuisse 0,44 m, tibia 0,40 m, pied 0,08 m).
const JUMP_HIPS: Array[float] = [0, 0.92, 0.18, 0.566, 0.26, 0.9, 0.36, 0.768, 0.62, 0.768, 0.72, 0.456, 0.95, 0.92, 1, 0.92]
const JUMP_THIGH: Array[float] = [0, 0, 0.18, 1.0, 0.26, 0.3, 0.36, 0.7, 0.62, 0.7, 0.72, 1.2, 0.95, 0, 1, 0]
const JUMP_KNEE: Array[float] = [0, 0, 0.18, -1.9, 0.26, -0.3, 0.36, -1.2, 0.62, -1.2, 0.72, -2.2, 0.95, 0, 1, 0]
const JUMP_LEAN: Array[float] = [0, 0, 0.18, -0.6, 0.26, -0.35, 0.36, -0.2, 0.62, -0.25, 0.72, -0.7, 0.95, 0, 1, 0]
const JUMP_SLING: Array[float] = [0.0, 0.0, 1.0, 0.0]
const JUMP_ARMS: Array[float] = [0.0, ArmPose.RIFLE, 0.16, ArmPose.REACH, 0.62, ArmPose.REACH, 0.72, ArmPose.PUSH, 0.95, ArmPose.RIFLE]

# Mort (instants en secondes) : les genoux cèdent, le corps bascule en arrière,
# puis les jambes se relâchent.
const DEATH_HIPS: Array[float] = [0.0, 0.92, 0.3, 0.6, 0.75, 0.6, 1.1, 0.92]
const DEATH_THIGH_L: Array[float] = [0.0, 0.0, 0.3, 0.75, 0.75, 0.7, 1.1, 0.5]
const DEATH_KNEE_L: Array[float] = [0.0, 0.0, 0.3, -1.4, 0.75, -1.2, 1.1, -1.0]
const DEATH_THIGH_R: Array[float] = [0.0, 0.0, 0.3, 0.6, 0.75, 0.4, 1.1, 0.05]
const DEATH_KNEE_R: Array[float] = [0.0, 0.0, 0.3, -1.2, 0.75, -0.6, 1.1, -0.1]
const DEATH_LEAN: Array[float] = [0.0, 0.0, 0.3, -0.35, 0.75, 0.15, 1.1, 0.0]
const DEATH_PITCH: Array[float] = [0.0, 0.0, 0.3, 0.05, 0.8, PI / 2.0, 1.1, PI / 2.0]
const DEATH_POS_Y: Array[float] = [0.0, 0.0, 0.3, 0.0, 0.8, 0.24, 1.1, 0.24]
const DEATH_POS_Z: Array[float] = [0.0, 0.0, 0.3, 0.0, 0.8, -0.5, 1.1, -0.9]
const DEATH_HEAD: Array[float] = [0.0, 0.0, 0.3, 0.4, 0.8, -0.3, 1.1, -0.1]

# Rechargement (instants 0..1) : chemin de la main gauche entre la poignée
# avant, le puits de chargeur, le bas (chargeur vide lâché), la poche de
# gilet et retour ; bascule de l'arme pendant l'opération.
const RELOAD_HAND_TIMES: Array[float] = [0.0, 0.15, 0.27, 0.48, 0.65, 0.74, 1.0]
const RELOAD_TILT: Array[float] = [0.0, 0.0, 0.12, 1.0, 0.85, 1.0, 1.0, 0.0]
const RELOAD_MAG_OUT := 0.2
const RELOAD_MAG_DROP := 0.3
const RELOAD_MAG_TAKEN := 0.46
const RELOAD_MAG_IN := 0.72

## Prises des mains sur l'arme (repère de l'arme).
const LEFT_GRIP := Vector3(0.0, -0.02, -0.33)
const LEFT_GRIP_PRONE := Vector3(0.0, -0.06, -0.12)
const RIGHT_GRIP := Vector3(0.0, -0.05, 0.05)
## Main gauche sous la droite, autour de la poignée du pistolet.
const PISTOL_LEFT_GRIP := Vector3(-0.03, -0.09, 0.02)
## Main gauche sur la poignée verticale du lance-grenades MGL.
const MGL_LEFT_GRIP := Vector3(0.0, -0.075, -0.33)
const MAG_WELL := Vector3(0.0, -0.17, -0.1)
const MAG_DROP := Vector3(0.0, -0.32, -0.08)
const MAG_BELOW := Vector3(0.0, -0.28, -0.12)
## Poche à chargeurs gauche du gilet (repère du torse).
const MAG_POUCH := Vector3(-0.105, 0.36, -0.22)

## Visée épaulée : le buste pivote (épaule gauche en avant), l'arme et la tête
## compensent pour rester dans l'axe.
const AIM_TWIST := -0.4
## Direction des coudes par défaut (repère du torse, x vers l'extérieur).
const ARM_POLE := Vector3(0.7, -1.0, 0.2)
## Rampé : bassin au ras du sol, buste relevé sur les coudes.
const PRONE_BODY_POS := Vector3(0.0, 0.18, 0.9)
const PRONE_CHEST := 0.2
const PRONE_HEAD := 1.2
## Reptation : avance du cycle (rad) par unité de `move_ratio` et par seconde,
## soit environ 0,8 m par cycle complet (un appui de chaque côté).
const CRAWL_PHASE_RATE := 24.0
## Direction des coudes au sol (repère du torse, x vers l'extérieur).
## Nage : corps un peu relevé vers l'avant, buste cambré, tête hors de l'eau.
const SWIM_PITCH := 0.1
const SWIM_CHEST := 0.22
const SWIM_HEAD := 1.0
const PRONE_ELBOW_POLE := Vector3(0.8, -0.4, -0.8)
const FLASH_DURATION := 0.05
const RECOIL_DECAY := 0.07
## Fusil à pompe : après le tir, le garde-main recule de `PUMP_TRAVEL` (m) puis
## revient, en `PUMP_TIME` secondes, `PUMP_DELAY` après le coup.
const PUMP_DELAY := 0.12
const PUMP_TIME := 0.45
const PUMP_TRAVEL := 0.1
const HIT_DURATION := 0.4
## Durée pendant laquelle l'arme reste épaulée après un tir.
const AIM_HOLD := 1.5

# Changements de posture vers ou depuis la position couchée. Poses clés :
# [inclinaison du corps, hauteur du bassin, avance du bassin (-Z = avant),
#  cuisse G, cuisse D, genou G, genou D, buste, tête, écart des jambes,
#  main gauche au sol (0 à 1), arme en position couchée (0 à 1)].
const POSE_STAND: Array[float] = [0.0, 0.92, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
const POSE_KNEEL: Array[float] = [0.0, 0.52, 0.0, 1.45, -0.1, -1.45, -1.47, -0.12, 0.12, 0.0, 0.0, 0.0]
const POSE_KNEES: Array[float] = [0.0, 0.52, 0.0, -0.05, -0.05, -1.5, -1.5, -0.45, 0.35, 0.05, 0.3, 0.3]
const POSE_ALL_FOURS: Array[float] = [-1.2, 0.5, 0.0, 1.2, 1.2, -1.5, -1.5, -0.15, 1.1, 0.08, 1.0, 1.0]
const POSE_PRONE: Array[float] = [-PI / 2.0, 0.18, -0.02, 0.0, 0.0, 0.0, 0.0, 0.2, 1.2, 0.12, 0.0, 1.0]
# Roulade (plongeon) : envol, corps tendu, puis réception sur les mains et
# couché.
const POSE_DIVE_AIR: Array[float] = [-1.05, 1.0, 0.0, -0.35, -0.2, -0.15, -0.35, 0.05, 0.75, 0.04, 0.0, 0.5]
const POSE_DIVE_LAND: Array[float] = [-1.45, 0.42, 0.0, 0.05, 0.15, -0.25, -0.5, 0.15, 1.1, 0.1, 0.7, 0.85]
const DIVE_TIME := 0.8
## Durées (s) : se coucher depuis debout / accroupi, se relever debout / accroupi.
const GO_PRONE_TIME := 1.1
const GO_PRONE_FROM_CROUCH_TIME := 0.9
const GET_UP_TIME := 1.1
const GET_UP_TO_CROUCH_TIME := 0.8

# Uppercut (assommer, instants 0..1 de la frappe) : armé (genoux fléchis,
# buste tourné à droite, poing droit à la hanche, main gauche qui saisit),
# impact (jambes et hanches qui se détendent, poing qui remonte en arc sous
# le menton), accompagnement vers le haut, retour.
const UPPERCUT_TIMES: Array[float] = [0.0, 0.3, 0.45, 0.6, 1.0]
const UPPERCUT_DIP: Array[float] = [0.0, 0.0, 0.3, 0.09, 0.45, 0.0, 0.6, 0.0, 1.0, 0.0]
const UPPERCUT_TWIST: Array[float] = [0.0, 0.0, 0.3, -0.4, 0.45, 0.25, 0.6, 0.3, 1.0, 0.0]
const UPPERCUT_LEAN: Array[float] = [0.0, 0.0, 0.3, -0.25, 0.45, -0.1, 0.6, 0.0, 1.0, 0.0]
## Fente vers la cible (m, -Z = avant) pour que le poing l'atteigne.
const UPPERCUT_LUNGE: Array[float] = [0.0, 0.0, 0.3, -0.1, 0.45, -0.38, 0.6, -0.38, 1.0, 0.0]
## Positions des poings (repère du torse) aux instants `UPPERCUT_TIMES`
## (la première est remplacée par la pose de départ).
const UPPERCUT_RIGHT: Array[Vector3] = [Vector3.ZERO, Vector3(0.24, 0.16, -0.06), Vector3(0.04, 0.6, -0.5), Vector3(0.02, 0.76, -0.36), Vector3.ZERO]
const UPPERCUT_LEFT: Array[Vector3] = [Vector3.ZERO, Vector3(-0.1, 0.5, -0.42), Vector3(-0.2, 0.5, -0.2), Vector3(-0.2, 0.52, -0.22), Vector3.ZERO]

# Coups de pied (jambe droite), instants 0..1 de la frappe : armé à 0,3,
# impact à 0,45, retour de jambe à 0,6, garde à 1. Pistes : rotation du
# bassin (vers la gauche), flexion de la jambe d'appui (m), buste (+ = en
# arrière), inclinaison latérale du buste, rotation du buste (compense le
# bassin), fente (m, - = en avant), cuisse droite (flexion, écart), genou
# droit, cheville droite.
const KICKS := {
	StrikeMove.FRONT_KICK: {
		"hip_yaw": [0.0, 0.0, 0.3, 0.15, 0.45, 0.2, 0.6, 0.15, 1.0, 0.0],
		"dip": [0.0, 0.0, 0.3, 0.04, 0.45, 0.03, 0.6, 0.04, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.3, 0.12, 0.45, 0.3, 0.6, 0.15, 1.0, 0.0],
		"side_lean": [0.0, 0.0, 1.0, 0.0],
		"torso_yaw": [0.0, 0.0, 0.3, -0.15, 0.45, -0.2, 0.6, -0.15, 1.0, 0.0],
		"lunge": [0.0, 0.0, 0.3, -0.05, 0.45, -0.22, 0.6, -0.18, 1.0, 0.0],
		"thigh_x": [0.0, 0.0, 0.3, 1.6, 0.45, 1.35, 0.6, 1.5, 1.0, 0.0],
		"thigh_z": [0.0, 0.0, 1.0, 0.0],
		"knee": [0.0, 0.0, 0.3, -2.1, 0.45, -0.05, 0.6, -1.9, 1.0, 0.0],
		"ankle": [0.0, 0.0, 0.3, 0.3, 0.45, 0.9, 0.6, 0.3, 1.0, 0.0],
	},
	StrikeMove.ROUNDHOUSE: {
		"hip_yaw": [0.0, 0.0, 0.3, 0.6, 0.45, 1.3, 0.6, 1.1, 1.0, 0.0],
		"dip": [0.0, 0.0, 0.3, 0.05, 0.45, 0.03, 0.6, 0.04, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.3, 0.1, 0.45, 0.15, 0.6, 0.1, 1.0, 0.0],
		"side_lean": [0.0, 0.0, 0.3, 0.25, 0.45, 0.5, 0.6, 0.4, 1.0, 0.0],
		"torso_yaw": [0.0, 0.0, 0.3, -0.3, 0.45, -0.8, 0.6, -0.7, 1.0, 0.0],
		"lunge": [0.0, 0.0, 0.3, -0.05, 0.45, -0.2, 0.6, -0.15, 1.0, 0.0],
		"thigh_x": [0.0, 0.0, 0.3, 0.9, 0.45, 0.3, 0.6, 0.5, 1.0, 0.0],
		"thigh_z": [0.0, 0.0, 0.3, 1.1, 0.45, 1.85, 0.6, 1.5, 1.0, 0.0],
		"knee": [0.0, 0.0, 0.3, -2.0, 0.45, -0.1, 0.6, -1.6, 1.0, 0.0],
		"ankle": [0.0, 0.0, 0.3, -0.5, 0.45, -0.9, 0.6, -0.5, 1.0, 0.0],
	},
	StrikeMove.SIDE_KICK: {
		"hip_yaw": [0.0, 0.0, 0.3, 1.35, 0.45, 1.45, 0.6, 1.4, 1.0, 0.0],
		"dip": [0.0, 0.0, 0.3, 0.05, 0.45, 0.03, 0.6, 0.04, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.3, 0.05, 0.45, 0.1, 0.6, 0.05, 1.0, 0.0],
		"side_lean": [0.0, 0.0, 0.3, 0.3, 0.45, 0.75, 0.6, 0.5, 1.0, 0.0],
		"torso_yaw": [0.0, 0.0, 0.3, -0.9, 0.45, -1.0, 0.6, -1.0, 1.0, 0.0],
		"lunge": [0.0, 0.0, 0.3, -0.05, 0.45, -0.25, 0.6, -0.2, 1.0, 0.0],
		"thigh_x": [0.0, 0.0, 0.3, 1.5, 0.45, 0.15, 0.6, 1.2, 1.0, 0.0],
		"thigh_z": [0.0, 0.0, 0.3, 0.3, 0.45, 1.55, 0.6, 0.6, 1.0, 0.0],
		"knee": [0.0, 0.0, 0.3, -2.2, 0.45, -0.05, 0.6, -2.0, 1.0, 0.0],
		"ankle": [0.0, 0.0, 0.3, 0.5, 0.45, 1.0, 0.6, 0.5, 1.0, 0.0],
	},
}
# Coups à mains nues décrits par des pistes (instants 0..1 de la frappe) :
# pistes du corps, toutes facultatives, comme pour les coups de pied
# (`dip`, `lean`, `lunge`, `hip_yaw`, `side_lean`, `torso_yaw`, `head`
# s'ajoutent à la pose ; `thigh_r`, `knee_r`, `spread_r` remplacent celle de la
# jambe droite), et trajets des mains (`times`, `left`, `right`, repère du
# torse ; la première et la dernière position sont remplacées par la main
# au repos). `pole` oriente les coudes ; `open` : mains ouvertes (saisie).
const ELBOW_TIMES: Array[float] = [0.0, 0.3, 0.45, 0.6, 1.0]
const KNEE_TIMES: Array[float] = [0.0, 0.25, 0.45, 0.62, 1.0]
const JAB_HOOK_TIMES: Array[float] = [0.0, 0.15, 0.3, 0.45, 0.6, 0.75, 1.0]
const SWEEP_TIMES: Array[float] = [0.0, 0.25, 0.5, 0.7, 1.0]
const HIP_THROW_TIMES: Array[float] = [0.0, 0.2, 0.5, 0.65, 1.0]
const GROUND_PUNCH_TIMES: Array[float] = [0.0, 0.3, 0.5, 0.7, 1.0]
const DISARM_TIMES: Array[float] = [0.0, 0.3, 0.5, 0.7, 1.0]
const MOVES := {
	# Coup de coude horizontal du bras droit, en pivotant le buste.
	StrikeMove.ELBOW: {
		"times": ELBOW_TIMES,
		"right": [Vector3.ZERO, Vector3(0.3, 0.5, -0.1), Vector3(-0.14, 0.6, -0.3), Vector3(-0.12, 0.58, -0.28), Vector3.ZERO] as Array[Vector3],
		"left": [Vector3.ZERO, Vector3(-0.12, 0.62, -0.28), Vector3(-0.2, 0.55, -0.15), Vector3(-0.12, 0.62, -0.28), Vector3.ZERO] as Array[Vector3],
		"pole": Vector3(0.35, 0.15, -1.0),
		"torso_yaw": [0.0, 0.0, 0.3, -0.55, 0.45, 0.6, 0.6, 0.55, 1.0, 0.0],
		"lunge": [0.0, 0.0, 0.3, -0.05, 0.45, -0.3, 0.6, -0.28, 1.0, 0.0],
		"dip": [0.0, 0.0, 0.3, 0.06, 0.45, 0.04, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.45, -0.1, 1.0, 0.0],
	},
	# Saisie par la nuque, deux mains derrière la tête de la cible, puis
	# genou droit remonté dans le ventre.
	StrikeMove.KNEE: {
		"times": KNEE_TIMES,
		"left": [Vector3.ZERO, Vector3(-0.1, 0.64, -0.44), Vector3(-0.08, 0.5, -0.42), Vector3(-0.08, 0.54, -0.42), Vector3.ZERO] as Array[Vector3],
		"right": [Vector3.ZERO, Vector3(0.1, 0.64, -0.44), Vector3(0.08, 0.5, -0.42), Vector3(0.08, 0.54, -0.42), Vector3.ZERO] as Array[Vector3],
		"open": true,
		"thigh_r": [0.0, 0.0, 0.25, 0.5, 0.45, 1.65, 0.62, 1.0, 1.0, 0.0],
		"knee_r": [0.0, 0.0, 0.25, -1.3, 0.45, -1.9, 0.62, -1.5, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.25, -0.08, 0.45, 0.15, 0.62, 0.05, 1.0, 0.0],
		"lunge": [0.0, 0.0, 0.25, -0.12, 0.45, -0.3, 0.62, -0.25, 1.0, 0.0],
		"dip": [0.0, 0.0, 0.45, 0.03, 1.0, 0.0],
		"head": [0.0, 0.0, 0.45, 0.25, 1.0, 0.0],
	},
	# Enchaînement : direct du gauche (0,3), puis crochet du droit (0,75).
	StrikeMove.JAB_HOOK: {
		"times": JAB_HOOK_TIMES,
		"left": [Vector3.ZERO, GUARD_LEFT, Vector3(-0.05, 0.6, -0.62), GUARD_LEFT, GUARD_LEFT, Vector3(-0.14, 0.62, -0.26), Vector3.ZERO] as Array[Vector3],
		"right": [Vector3.ZERO, GUARD_RIGHT, GUARD_RIGHT, GUARD_RIGHT, Vector3(0.36, 0.55, -0.16), Vector3(-0.04, 0.6, -0.48), Vector3.ZERO] as Array[Vector3],
		"pole": Vector3(0.9, -0.3, 0.0),
		"torso_yaw": [0.0, 0.0, 0.15, -0.1, 0.3, -0.35, 0.45, -0.1, 0.6, -0.4, 0.75, 0.6, 1.0, 0.0],
		"lunge": [0.0, 0.0, 0.3, -0.22, 0.45, -0.12, 0.75, -0.3, 1.0, 0.0],
		"dip": [0.0, 0.0, 0.3, 0.04, 0.6, 0.06, 0.75, 0.03, 1.0, 0.0],
		"head": [0.0, 0.0, 0.15, 0.12, 0.9, 0.12, 1.0, 0.0],
	},
	# Balayage : accroupi d'un coup, main gauche au sol, la jambe droite
	# tendue au ras du sol balaie en arc en pivotant sur l'appui.
	StrikeMove.SWEEP: {
		"times": SWEEP_TIMES,
		"left": [Vector3.ZERO, Vector3(-0.3, 0.05, -0.32), Vector3(-0.32, -0.05, -0.28), Vector3(-0.3, 0.0, -0.3), Vector3.ZERO] as Array[Vector3],
		"right": [Vector3.ZERO, Vector3(0.14, 0.5, -0.24), Vector3(0.2, 0.4, -0.2), Vector3(0.16, 0.45, -0.22), Vector3.ZERO] as Array[Vector3],
		"dip": [0.0, 0.0, 0.25, 0.4, 0.5, 0.44, 0.7, 0.4, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.25, -0.35, 0.5, -0.45, 0.7, -0.35, 1.0, 0.0],
		"hip_yaw": [0.0, 0.0, 0.25, 0.3, 0.5, 1.4, 0.7, 1.6, 1.0, 0.0],
		"torso_yaw": [0.0, 0.0, 0.25, -0.25, 0.5, -1.0, 0.7, -1.1, 1.0, 0.0],
		"thigh_r": [0.0, 0.0, 0.25, 0.7, 0.5, 0.35, 0.7, 0.45, 1.0, 0.0],
		"knee_r": [0.0, 0.0, 0.25, -1.3, 0.5, -0.1, 0.7, -0.3, 1.0, 0.0],
		"spread_r": [0.0, 0.0, 0.25, 0.4, 0.5, 1.2, 0.7, 1.0, 1.0, 0.0],
		"head": [0.0, 0.0, 0.5, 0.2, 1.0, 0.0],
	},
	# Projection : saisie au col et à la manche, pivot de la hanche sous la
	# cible, buste penché en avant pour la faire basculer, mains tirées vers
	# le bas.
	StrikeMove.HIP_THROW: {
		"times": HIP_THROW_TIMES,
		"right": [Vector3.ZERO, Vector3(0.06, 0.6, -0.42), Vector3(0.24, 0.25, -0.3), Vector3(0.2, 0.2, -0.32), Vector3.ZERO] as Array[Vector3],
		"left": [Vector3.ZERO, Vector3(-0.18, 0.46, -0.42), Vector3(0.05, 0.2, -0.35), Vector3(0.0, 0.2, -0.35), Vector3.ZERO] as Array[Vector3],
		"open": true,
		"dip": [0.0, 0.0, 0.2, 0.12, 0.5, 0.18, 0.65, 0.12, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.2, -0.1, 0.5, -0.6, 0.65, -0.5, 1.0, 0.0],
		"hip_yaw": [0.0, 0.0, 0.2, 0.4, 0.5, 1.1, 0.65, 0.9, 1.0, 0.0],
		"torso_yaw": [0.0, 0.0, 0.2, -0.2, 0.5, -0.5, 0.65, -0.4, 1.0, 0.0],
		"lunge": [0.0, 0.0, 0.2, -0.2, 0.5, -0.15, 1.0, 0.0],
		"head": [0.0, 0.0, 0.5, 0.3, 1.0, 0.0],
	},
	# Frappe au sol : genoux fléchis au plus bas, main gauche sur la poitrine
	# de l'homme à terre, poing droit vers le sol.
	StrikeMove.GROUND_PUNCH: {
		"times": GROUND_PUNCH_TIMES,
		"left": [Vector3.ZERO, Vector3(-0.15, 0.05, -0.45), Vector3(-0.15, -0.05, -0.45), Vector3(-0.15, 0.0, -0.45), Vector3.ZERO] as Array[Vector3],
		"right": [Vector3.ZERO, Vector3(0.22, 0.5, -0.12), Vector3(0.05, -0.12, -0.5), Vector3(0.06, 0.0, -0.45), Vector3.ZERO] as Array[Vector3],
		"dip": [0.0, 0.0, 0.3, 0.45, 0.5, 0.5, 0.7, 0.45, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.3, -0.45, 0.5, -0.7, 0.7, -0.55, 1.0, 0.0],
		"torso_yaw": [0.0, 0.0, 0.3, -0.35, 0.5, 0.3, 1.0, 0.0],
		"head": [0.0, 0.0, 0.3, 0.3, 0.5, 0.45, 1.0, 0.0],
	},
	# Désarmement : les deux mains saisissent l'arme de la cible, la tordent
	# et l'arrachent vers la hanche droite.
	StrikeMove.DISARM: {
		"times": DISARM_TIMES,
		"left": [Vector3.ZERO, Vector3(-0.08, 0.42, -0.55), Vector3(-0.06, 0.4, -0.52), Vector3(0.12, 0.25, -0.3), Vector3.ZERO] as Array[Vector3],
		"right": [Vector3.ZERO, Vector3(0.12, 0.36, -0.52), Vector3(0.14, 0.32, -0.5), Vector3(0.32, 0.15, -0.18), Vector3.ZERO] as Array[Vector3],
		"open": true,
		"lunge": [0.0, 0.0, 0.3, -0.25, 0.5, -0.3, 0.7, -0.08, 1.0, 0.0],
		"torso_yaw": [0.0, 0.0, 0.3, 0.1, 0.5, 0.15, 0.7, -0.7, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.3, -0.12, 0.5, -0.1, 0.7, 0.12, 1.0, 0.0],
		"dip": [0.0, 0.0, 0.3, 0.05, 0.7, 0.08, 1.0, 0.0],
	},
	# Coup de hachette : bras droit armé haut au-dessus de l'épaule, main
	# gauche en garde, puis coup de haut en bas en avançant le pied gauche.
	StrikeMove.HATCHET_CHOP: {
		"times": [0.0, 0.35, 0.45, 0.6, 0.78, 1.0] as Array[float],
		"right": [Vector3.ZERO, Vector3(0.22, 0.9, 0.12), Vector3(0.2, 0.92, 0.08), Vector3(0.06, 0.38, -0.52), Vector3(0.02, 0.26, -0.42), Vector3.ZERO] as Array[Vector3],
		"left": [Vector3.ZERO, Vector3(-0.14, 0.52, -0.32), Vector3(-0.14, 0.52, -0.32), Vector3(-0.24, 0.36, -0.12), Vector3(-0.24, 0.34, -0.1), Vector3.ZERO] as Array[Vector3],
		"torso_yaw": [0.0, 0.0, 0.35, -0.4, 0.45, -0.45, 0.6, 0.25, 0.78, 0.2, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.35, 0.18, 0.45, 0.2, 0.6, -0.4, 0.78, -0.35, 1.0, 0.0],
		"lunge": [0.0, 0.0, 0.45, 0.06, 0.6, -0.22, 0.78, -0.2, 1.0, 0.0],
		"dip": [0.0, 0.0, 0.45, 0.0, 0.6, 0.1, 0.78, 0.08, 1.0, 0.0],
		"head": [0.0, 0.0, 0.45, -0.15, 0.6, 0.25, 1.0, 0.0],
		"thigh_l": [0.0, 0.0, 0.45, 0.05, 0.6, 0.32, 0.8, 0.3, 1.0, 0.0],
		"knee_l": [0.0, 0.0, 0.45, -0.05, 0.6, -0.12, 0.8, -0.1, 1.0, 0.0],
		"thigh_r": [0.0, 0.0, 0.6, -0.15, 0.8, -0.12, 1.0, 0.0],
		"knee_r": [0.0, 0.0, 0.6, -0.2, 0.8, -0.18, 1.0, 0.0],
	},
}

## Instant (0 à 1) où porte le coup décisif des mouvements de `MOVES` qui ne
## frappent pas à `Commando.STRIKE_HIT_TIME`, et premier coup d'un
## enchaînement.
const MOVE_HIT_TIMES := {StrikeMove.JAB_HOOK: 0.75, StrikeMove.SWEEP: 0.5, StrikeMove.HIP_THROW: 0.5, StrikeMove.GROUND_PUNCH: 0.5, StrikeMove.DISARM: 0.6, StrikeMove.HATCHET_CHOP: 0.58}
const MOVE_FIRST_HIT := {StrikeMove.JAB_HOOK: 0.3}

# Coup de crosse (arme en main) : l'arme recule sur la hanche droite, crosse
# en avant, puis la crosse est projetée vers le visage avec rotation du buste
# et fente. Instants 0..1 de la frappe.
const BUTT_TIMES: Array[float] = [0.0, 0.3, 0.45, 0.6, 1.0]
const BUTT_DIP: Array[float] = [0.0, 0.0, 0.3, 0.06, 0.45, 0.02, 0.6, 0.02, 1.0, 0.0]
const BUTT_TWIST: Array[float] = [0.0, 0.0, 0.3, -0.45, 0.45, 0.3, 0.6, 0.3, 1.0, 0.0]
const BUTT_LEAN: Array[float] = [0.0, 0.0, 0.3, 0.05, 0.45, -0.15, 0.6, -0.1, 1.0, 0.0]
const BUTT_LUNGE: Array[float] = [0.0, 0.0, 0.3, 0.0, 0.45, -0.5, 0.6, -0.45, 1.0, 0.0]

# Prises par derrière, la victime à `GRAB_DISTANCE` devant l'opérateur.
# Étranglement : bras droit autour du cou, main gauche derrière la tête,
# buste tiré en arrière ; à la fin, il accompagne le corps vers le sol.
const CHOKE_TIMES: Array[float] = [0.0, 0.08, 0.8, 0.92, 1.0]
const CHOKE_RIGHT: Array[Vector3] = [Vector3.ZERO, Vector3(-0.12, 0.52, -0.42), Vector3(-0.12, 0.5, -0.42), Vector3(-0.1, 0.25, -0.42), Vector3.ZERO]
const CHOKE_LEFT: Array[Vector3] = [Vector3.ZERO, Vector3(0.0, 0.68, -0.34), Vector3(0.0, 0.66, -0.34), Vector3(0.08, 0.3, -0.4), Vector3.ZERO]
const CHOKE_LEAN: Array[float] = [0.0, 0.0, 0.08, 0.12, 0.8, 0.2, 0.92, -0.35, 1.0, 0.0]
const CHOKE_DIP: Array[float] = [0.0, 0.0, 0.08, 0.04, 0.8, 0.08, 0.92, 0.28, 1.0, 0.0]
# Égorgement : main gauche sur la bouche, lame de droite à gauche sous le menton.
const CUT_TIMES: Array[float] = [0.0, 0.2, 0.45, 0.62, 1.0]
const CUT_RIGHT: Array[Vector3] = [Vector3.ZERO, Vector3(0.28, 0.5, -0.4), Vector3(0.22, 0.54, -0.44), Vector3(-0.22, 0.5, -0.44), Vector3.ZERO]
const CUT_LEFT: Array[Vector3] = [Vector3.ZERO, Vector3(-0.04, 0.62, -0.48), Vector3(-0.04, 0.62, -0.46), Vector3(-0.02, 0.6, -0.44), Vector3.ZERO]
const CUT_LEAN: Array[float] = [0.0, 0.0, 0.2, 0.1, 0.45, 0.15, 0.62, 0.1, 1.0, 0.0]
const CUT_DIP: Array[float] = [0.0, 0.0, 0.2, 0.03, 0.62, 0.05, 1.0, 0.0]
## Distance entre l'opérateur et la victime d'une prise par derrière (m).
const GRAB_DISTANCE := 0.45
## Poussée d'un ennemi qui repousse l'opérateur (instants de 0 à 1) :
## arme ou mains ramenées contre la poitrine, puis projetées en avant.
const SHOVE_TIMES: Array[float] = [0.0, 0.3, 0.5, 1.0]
const SHOVE_LEFT: Array[Vector3] = [Vector3.ZERO, Vector3(-0.18, 0.48, -0.22), Vector3(-0.18, 0.52, -0.58), Vector3.ZERO]
const SHOVE_RIGHT: Array[Vector3] = [Vector3.ZERO, Vector3(0.18, 0.48, -0.22), Vector3(0.18, 0.52, -0.58), Vector3.ZERO]
const SHOVE_LEAN: Array[float] = [0.0, 0.0, 0.3, 0.08, 0.5, -0.3, 1.0, 0.0]
const SHOVE_LUNGE: Array[float] = [0.0, 0.0, 0.3, 0.05, 0.5, -0.35, 1.0, 0.0]
## Lancer de couteau (instants de 0 à 1) : main droite armée derrière la
## tête, bras gauche tendu vers la cible, lâcher, puis accompagnement.
const THROW_TIMES: Array[float] = [0.0, 0.35, 0.55, 0.75, 1.0]
const THROW_RELEASE := 0.55
const THROW_RIGHT: Array[Vector3] = [Vector3.ZERO, Vector3(0.26, 0.74, 0.1), Vector3(0.14, 0.66, -0.46), Vector3(0.02, 0.36, -0.38), Vector3.ZERO]
const THROW_LEFT: Array[Vector3] = [Vector3.ZERO, Vector3(-0.1, 0.56, -0.44), Vector3(-0.2, 0.44, -0.2), Vector3(-0.24, 0.34, -0.08), Vector3.ZERO]
const THROW_LEAN: Array[float] = [0.0, 0.0, 0.35, 0.12, 0.55, -0.2, 0.75, -0.25, 1.0, 0.0]
const THROW_TWIST: Array[float] = [0.0, 0.0, 0.35, -0.45, 0.55, 0.25, 0.75, 0.3, 1.0, 0.0]
const THROW_LUNGE: Array[float] = [0.0, 0.0, 0.35, 0.05, 0.55, -0.15, 0.75, -0.18, 1.0, 0.0]
## Gestes de lancer (`ThrowStyle`), au format de `MOVES` : mains (repère du
## torse) aux instants `times`, pistes du corps ; jambes (`thigh_l`, `knee_l`,
## `thigh_r`, `knee_r`) et flexion (`dip`) debout seulement. `release` :
## instant où l'objet part ; `duration` : rapportée à `throw_time`.
## Grenade : la main gauche vient dégoupiller (0,15 à 0,27), puis le bras
## droit s'arme derrière la tête, le gauche montre la cible, pas en avant du
## pied gauche, lâcher et accompagnement en travers du corps.
const THROWS := {
	ThrowStyle.KNIFE: {
		"times": THROW_TIMES, "right": THROW_RIGHT, "left": THROW_LEFT,
		"lean": THROW_LEAN, "torso_yaw": THROW_TWIST, "lunge": THROW_LUNGE,
		"release": THROW_RELEASE, "duration": 1.0,
	},
	ThrowStyle.OVERHAND: {
		"times": [0.0, 0.15, 0.27, 0.45, 0.58, 0.78, 1.0] as Array[float],
		"right": [Vector3.ZERO, Vector3(0.06, 0.42, -0.3), Vector3(0.08, 0.44, -0.28), Vector3(0.32, 0.8, 0.3), Vector3(0.16, 0.82, -0.5), Vector3(-0.12, 0.32, -0.38), Vector3.ZERO] as Array[Vector3],
		"left": [Vector3.ZERO, Vector3(0.0, 0.44, -0.3), Vector3(-0.2, 0.5, -0.34), Vector3(-0.12, 0.62, -0.58), Vector3(-0.24, 0.32, -0.14), Vector3(-0.26, 0.28, -0.06), Vector3.ZERO] as Array[Vector3],
		"torso_yaw": [0.0, 0.0, 0.27, 0.0, 0.45, -0.7, 0.58, 0.35, 0.78, 0.5, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.27, -0.05, 0.45, 0.15, 0.58, -0.25, 0.78, -0.35, 1.0, 0.0],
		"lunge": [0.0, 0.0, 0.45, 0.08, 0.58, -0.15, 0.78, -0.22, 1.0, 0.0],
		"head": [0.0, 0.0, 0.45, -0.15, 0.6, 0.0, 1.0, 0.0],
		"thigh_l": [0.0, 0.0, 0.4, 0.05, 0.55, 0.45, 0.8, 0.45, 1.0, 0.0],
		"knee_l": [0.0, 0.0, 0.4, -0.1, 0.55, -0.25, 0.8, -0.2, 1.0, 0.0],
		"thigh_r": [0.0, 0.0, 0.45, 0.1, 0.6, -0.25, 0.8, -0.2, 1.0, 0.0],
		"knee_r": [0.0, 0.0, 0.45, -0.15, 0.6, -0.35, 0.8, -0.3, 1.0, 0.0],
		"release": 0.57, "duration": 1.5,
	},
	ThrowStyle.LOB: {
		"times": [0.0, 0.15, 0.27, 0.45, 0.6, 0.75, 1.0] as Array[float],
		"right": [Vector3.ZERO, Vector3(0.06, 0.42, -0.3), Vector3(0.08, 0.42, -0.28), Vector3(0.26, 0.02, 0.28), Vector3(0.14, 0.32, -0.5), Vector3(0.1, 0.5, -0.42), Vector3.ZERO] as Array[Vector3],
		"left": [Vector3.ZERO, Vector3(0.0, 0.44, -0.3), Vector3(-0.2, 0.48, -0.34), Vector3(-0.18, 0.4, -0.4), Vector3(-0.22, 0.32, -0.25), Vector3(-0.24, 0.3, -0.12), Vector3.ZERO] as Array[Vector3],
		"dip": [0.0, 0.0, 0.27, 0.0, 0.45, 0.14, 0.6, 0.08, 0.75, 0.02, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.27, -0.05, 0.45, -0.3, 0.6, -0.15, 0.75, -0.05, 1.0, 0.0],
		"torso_yaw": [0.0, 0.0, 0.45, -0.25, 0.6, 0.1, 1.0, 0.0],
		"lunge": [0.0, 0.0, 0.45, -0.02, 0.6, -0.1, 0.75, -0.1, 1.0, 0.0],
		"thigh_l": [0.0, 0.0, 0.3, 0.0, 0.45, 0.35, 0.75, 0.3, 1.0, 0.0],
		"knee_l": [0.0, 0.0, 0.3, 0.0, 0.45, -0.35, 0.75, -0.25, 1.0, 0.0],
		"release": 0.6, "duration": 1.3,
	},
	ThrowStyle.FLICK: {
		"times": [0.0, 0.35, 0.5, 0.7, 1.0] as Array[float],
		"right": [Vector3.ZERO, Vector3(0.3, 0.6, 0.12), Vector3(0.18, 0.58, -0.45), Vector3(0.0, 0.38, -0.35), Vector3.ZERO] as Array[Vector3],
		"left": [Vector3.ZERO, Vector3(-0.12, 0.5, -0.35), Vector3(-0.2, 0.4, -0.2), Vector3(-0.24, 0.32, -0.08), Vector3.ZERO] as Array[Vector3],
		"torso_yaw": [0.0, 0.0, 0.35, -0.35, 0.5, 0.2, 0.7, 0.25, 1.0, 0.0],
		"lean": [0.0, 0.0, 0.35, 0.06, 0.5, -0.12, 1.0, 0.0],
		"release": 0.5, "duration": 0.75,
	},
}
## En deçà de cette distance (m), une grenade est lobée à la cuillère.
const LOB_DISTANCE := 5.0
## Mains sur une caisse (repère du modèle, main droite ; la gauche est
## symétrique) : à plat sur le flanc pour pousser, agrippées au rebord
## supérieur pour tirer. L'unité se tient à `CRATE_GRIP_GAP` du flanc.
const CRATE_PUSH_HAND := Vector3(0.2, 1.02, -0.42)
const CRATE_PULL_HAND := Vector3(0.22, 1.16, -0.42)
const CRATE_GRIP_GAP := 0.4
## Démarche en poussant ou tirant : avance de phase par unité de
## `move_ratio` (un cycle de deux pas d'environ 0,45 m pour une vitesse de
## marche de 3 m/s), amplitude des cuisses (pas de 0,45 m), position moyenne
## des cuisses (pieds en arrière pour pousser, en avant pour tirer) et
## levée du genou de la jambe qui avance.
const CRATE_PHASE_RATE := 21.0
const CRATE_STRIDE := 0.27
const CRATE_PUSH_THIGH := -0.12
const CRATE_PULL_THIGH := 0.22
const CRATE_KNEE_LIFT := 0.9
## Parade à mains nues : avant-bras croisés devant le visage.
const PARRY_LEFT := Vector3(-0.06, 0.74, -0.3)
const PARRY_RIGHT := Vector3(0.1, 0.7, -0.27)
## Ennemi déséquilibré : bras écartés pour se rattraper.
const STAGGER_LEFT := Vector3(-0.36, 0.3, -0.12)
const STAGGER_RIGHT := Vector3(0.36, 0.3, -0.12)

# Chute vers l'avant (attaqué par derrière) : à genoux, puis face contre terre.
const DEATH_FWD_HIPS: Array[float] = [0.0, 0.92, 0.35, 0.55, 0.8, 0.7, 1.1, 0.92]
const DEATH_FWD_THIGH: Array[float] = [0.0, 0.0, 0.35, -0.05, 0.8, 0.3, 1.1, 0.1]
const DEATH_FWD_KNEE: Array[float] = [0.0, 0.0, 0.35, -1.5, 0.8, -0.8, 1.1, -0.2]
const DEATH_FWD_LEAN: Array[float] = [0.0, 0.0, 0.35, -0.3, 0.8, 0.0, 1.1, 0.0]
const DEATH_FWD_PITCH: Array[float] = [0.0, 0.0, 0.35, 0.0, 0.85, -PI / 2.0, 1.1, -PI / 2.0]
const DEATH_FWD_POS_Y: Array[float] = [0.0, 0.0, 0.35, 0.0, 0.85, 0.15, 1.1, 0.15]
const DEATH_FWD_POS_Z: Array[float] = [0.0, 0.0, 0.35, 0.0, 0.85, 0.6, 1.1, 0.9]

## Garde des poings pendant un coup de pied (repère du torse).
## Main gauche autour du cou de l'otage, tenu à `GRAB_DISTANCE` devant.
const HOSTAGE_LEFT := Vector3(0.06, 0.66, -0.36)
## Corps porté sur les épaules : la main gauche tient son bras pendant sur
## le devant, la droite enserre ses jambes (repère du torse).
const CARRY_LEFT := Vector3(-0.2, 0.6, -0.2)
const CARRY_RIGHT := Vector3(0.2, 0.64, -0.16)
const HANDS_UP_LEFT := Vector3(-0.24, 0.98, -0.08)
const HANDS_UP_RIGHT := Vector3(0.24, 0.98, -0.08)
const GUARD_LEFT := Vector3(-0.12, 0.62, -0.28)
const GUARD_RIGHT := Vector3(0.14, 0.58, -0.22)

## Durée (s) pour passer l'arme à la bretelle, ou pour la reprendre en main.
const SLING_TIME := 0.7
## Durée pour sortir le pistolet de l'étui (ou l'y remettre).
const DRAW_TIME := 0.45
## Pistolet dans son étui de cuisse (repère du torse), canon vers le bas.
const HOLSTER := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.2, -0.04, 0.03))
## Bouclier balistique : taille du panneau (m), poignée (repère du
## bouclier, derrière le panneau), temps pour le lever ou le passer dans le
## dos, et décalage de l'arme de poing (repère du torse), tenue à droite du
## bouclier.
const SHIELD_SIZE := Vector2(0.56, 0.92)
## Taille relative de la silhouette féminine.
const FEMALE_SCALE := 0.95
const SHIELD_HANDLE := Vector3(0.0, 0.0, 0.07)
const SHIELD_TIME := 0.35
const SHIELD_PISTOL_OFFSET := Vector3(0.2, 0.08, -0.06)
## Part de levée au-delà de laquelle le bouclier arrête les balles.
const SHIELD_GUARD := 0.8
## Mains libres, arme à la bretelle (repère du torse).
const FREE_HAND := Vector3(0.27, 0.08, -0.12)

const HIP_HEIGHT := 0.92
## Fondu des poids de part et d'autre du genou et du coude (m).
const JOINT_BLEND := 0.08
## Écart des épaules (m, de l'axe à l'articulation) : un peu plus que chez un
## adulte moyen (0,19 m), pour une silhouette lisible vue de haut.
const SHOULDER_HALF_WIDTH := 0.21
## Main : de l'articulation du poignet aux jointures, et allongement des
## doigts (proportions d'une main d'adulte, environ 18 cm).
const PALM_LENGTH := 0.078
const FINGER_SCALE := 1.4
## Décalage des objets tenus vers le creux de la main allongée (leurs
## positions datent d'une paume de 5,2 cm).
const HELD_SHIFT := (PALM_LENGTH - 0.052) * 0.5
## Échelle du crâne (largeur, hauteur, profondeur) : la tête mesure environ
## 17 × 23 × 20 cm, le corps près de 7,8 hauteurs de tête.
const SKULL_SCALE := Vector3(0.84, 0.91, 0.9)
## Hauteur (repère du bassin) où le haut rejoint le pantalon, sous le
## ceinturon.
const TORSO_SPLIT := 0.085
## Bassin : jointure entre les os des hanches et du buste, à la hauteur de
## l'articulation des hanches, et fondu de part et d'autre (m). Sous le
## ceinturon, le bassin suit entièrement le buste.
const PELVIS_BLEND := Vector2(-0.02, 0.07)
## Assis : hauteur du bassin (assise d'un siège du Viper à 0,48 m) et recul
## du bassin derrière les pieds (m).
const SEAT_HIPS := 0.52
const SEAT_BACK := 0.36
## Distance (m) entre l'axe du corps et une corde verticale tenue à deux
## mains, devant la poitrine ; hauteur des mains au-dessus des pieds, la
## plus haute (pour accrocher l'unité sous le point d'attache de la corde).
const ROPE_GAP := 0.24
const ROPE_HAND_HEIGHT := 1.86
## Montée main après main : une main serre la corde du bras tendu
## (`ROPE_HAND_HEIGHT`) jusqu'au ventre (`ROPE_PULL_LOW`, repère du
## torse) pendant `ROPE_GRIP_SHARE` du cycle, puis lâche et reprend plus
## haut ; l'autre main suit à une demi-période. Un cycle fait monter le
## corps de la course d'une main divisée par cette part, de sorte que la
## main serrée reste immobile sur la corde.
const ROPE_PULL_LOW := 0.3
const ROPE_GRIP_SHARE := 0.8
const THIGH_LENGTH := 0.44
## Bras plus long que l'avant-bras, comme chez un adulte (le total ne
## change pas : mêmes allonges pour les prises et l'IK). Les sections de
## `BodyMesh` sont dessinées pour 0,29 m.
const UPPER_ARM_LENGTH := 0.31
const FOREARM_LENGTH := 0.27
const ARM_SECTIONS_LENGTH := 0.29
const SHIN_LENGTH := 0.40
## Hauteur de la tige des rangers, et dessous de la semelle sous la cheville.
const BOOT_SHAFT := 0.17
const BOOT_SOLE := -0.08
## Débattement de la cheville (rad) : négatif = pointe vers le bas.
const ANKLE_MIN := -0.9
const ANKLE_MAX := 1.0
## Un genou à terre : flexion du genou arrière (le tibia remonte vers la
## cheville) et inclinaison du pied arrière par rapport au bassin (pointe en
## bas, un peu vers l'avant).
const KNEEL_REAR_KNEE := -1.8
const KNEEL_REAR_FOOT := -1.22
const IRIS_REST := Vector3(0.036, 0.192, -0.0895)
## Profondeur du centre des yeux : dans l'orbite, sous l'arcade.
const EYE_DEPTH := -0.085
## Échelle verticale de la paupière, œil ouvert (1 : fermé).
const LID_OPEN := 0.08
## Paupière ouverte selon la forme des yeux (`GearCatalog.EYES`).
var _lid_open: float = LID_OPEN
## Forme de la mâchoire (`GearCatalog.JAWS`) et matériau du visage (peau,
## ou peau peinte : `face_paint`).
var _jaw: StringName = &"normal"
var _m_face: StandardMaterial3D
const BLINK_DURATION := 0.16
## Durée du geste de ramassage (voir `play_pickup`).
const PICKUP_DURATION := 0.7
## Main au sol pendant le ramassage (repère du modèle, côté droit).
const PICKUP_HAND := Vector3(0.2, 0.15, -0.45)
## Travail des mains : mise en place (s⁻¹), mains de la pose d'une charge
## (au sol devant soi), hauteur des mains pour soigner (debout, baissé),
## rythme (rad/s) et ampleur (m) du tapotement et du pansement enroulé.
const WORK_RATE := 3.0
const PLANT_LEFT := Vector3(-0.13, 0.1, -0.48)
const PLANT_RIGHT := Vector3(0.11, 0.13, -0.46)
const HEAL_HEIGHT := Vector2(1.2, 0.72)
const WORK_TAP := 9.0
const WORK_WRAP := 7.0
const WORK_SWING := 0.05

@export var uniform_color := Color(0.30, 0.33, 0.24)
@export var gear_color := Color(0.16, 0.17, 0.14)
@export var boot_color := Color(0.12, 0.10, 0.08)
@export var weapon_color := Color(0.07, 0.07, 0.08)
@export var skin_color := Color(0.80, 0.62, 0.50)
## Couleur d'identification de l'équipe (écussons d'épaule, marqueur de casque).
@export var team_color := Color(0.15, 0.45, 0.95)
## Équipement d'opérateur (casque balistique, rails, cagoule, gilet
## porte-plaques) ; sinon, tenue des soldats ennemis (`_guard_look`) :
## casque ancien, casquette ou béret, visage découvert, gilet à chargeurs.
@export var operator_helmet := true
@export var helmet_color := Color(0.25, 0.27, 0.2)
## Civil (VIP, otage) : costume, chemise et cravate, mains nues, chaussures de
## ville, sans aucun équipement militaire (à combiner avec un `outfit` sans
## accessoires et `set_armed(false)`).
@export var civilian := false

## Personnalisation d'un opérateur (tenue, accessoires, visage, armes) ; null :
## apparence donnée par les réglages ci-dessus (ennemis). Changer de profil
## reconstruit le modèle.
## Pas de bruits de pas (aperçu de l'écran « Opérateurs »).
var silent: bool = false
## Boiterie (0 à 1) d'un blessé : à chaque pas sur la jambe touchée, la
## hanche plonge et le buste penche.
var limp: float = 0.0
## Éditeur Godot : la pose de repos est calculée une fois.
var _editor_posed: bool = false
## Jumelles de vision nocturne abaissées devant les yeux (sinon relevées).
var nvg_lowered: bool = false:
	set(value):
		nvg_lowered = value
		_show_nvg()

var outfit: OperatorProfile:
	set(value):
		outfit = value
		if _body != null:
			_rebuild()

## Posture affichée. Se coucher et se relever sont animés (voir
## `is_changing_posture`) ; entre debout et accroupi, la pose est interpolée.
var posture: Posture = Posture.STANDING:
	set(value):
		if value == posture:
			return
		if (value == Posture.PRONE or posture == Posture.PRONE) and _body != null and not is_dead and climb_progress < 0.0:
			_start_transition(posture, value)
		posture = value
## Assis sur un siège (place du Viper), accroupi seulement : bassin sur
## l'assise derrière les pieds, cuisses à l'horizontale, tibias droits.
var seated: bool = false
## 0 = immobile, 1 = marche, 2 = course.
var move_ratio: float = 0.0
## Unité morte (ou inconsciente) : elle s'effondre puis reste étendue.
var is_dead: bool = false:
	set(value):
		if value and not is_dead:
			_death_time = 0.0
			_death_prone = posture == Posture.PRONE
			_death_forward = death_forward and not _death_prone
			death_forward = false
			_death_twist = randf_range(-0.4, 0.4)
		is_dead = value
## À régler avant `is_dead` : la chute se fait vers l'avant (face contre terre).
var death_forward: bool = false
## Saisi par derrière : il se débat, mains à la gorge, et faiblit.
var grabbed: bool = false:
	set(value):
		if value and not grabbed:
			_grab_time = 0.0
		grabbed = value
## Vrai quand l'unité vise une cible : arme épaulée.
var aiming: bool = false
## Vrai pour passer l'arme à la bretelle (mains libres pour grimper, frapper…),
## faux pour la reprendre en main. Le geste prend `SLING_TIME`.
var weapon_slung: bool = false
## À la nage (`Commando.is_swimming`) : allongé à la surface, battements de
## jambes et brasse ; en tenue de nageur, masque et palmes.
var swimming: bool = false
## Avancement du rechargement (0 à 1) ; négatif hors rechargement.
var reload_progress: float = -1.0
## Avancement de l'animation d'escalade (0 à 1), piloté par l'unité ;
## négatif quand aucune escalade n'est en cours.
var climb_progress: float = -1.0
## Vrai pour l'animation de descente, faux pour la montée.
var climb_descending: bool = false
## Vrai si la descente est un saut (du haut d'un mur).
var climb_jump: bool = false
## Montée ou descente d'une échelle : avancement du cycle de barreaux (une
## unité par paire de barreaux, croissant en montant), piloté par l'unité ;
## négatif hors échelle.
var ladder_phase: float = -1.0
## Sur une corde verticale (rappel, treuil) : pose et balancement, pilotés
## par l'appareil. La corde passe à `ROPE_GAP` m devant la poitrine.
var rope_move: RopeMove = RopeMove.NONE:
	set(value):
		rope_move = value
		_rope_last_y = NAN
## Vrai si le modèle porte sa carabine ; sans arme, les bras pendent le long du corps.
var is_armed: bool = true
## Mains en l'air (désarmé, il se rend).
var hands_up: bool = false
## Bouclier humain : le bras gauche tient l'otage par le cou, l'arme de
## poing dans la main droite.
## Porte un corps sur les épaules (pose des bras).
var carrying: bool = false
var hostage_hold: bool = false:
	set(value):
		# Au sortir de la saisie, le bras reste en place autour du cou.
		if value and not hostage_hold and strike_progress >= 0.0:
			_hostage = 1.0
		hostage_hold = value
## Avancement d'une attaque au corps à corps (0 à 1) ; négatif hors attaque.
var strike_progress: float = -1.0
## Vrai si l'attaque se fait au couteau (lame visible), faux pour un coup de poing.
var strike_with_knife: bool = false
## Coup porté quand la frappe se fait sans couteau. Les coups de pied ne se
## donnent que debout ; dans une autre posture, c'est un uppercut.
var strike_move: StrikeMove = StrikeMove.UPPERCUT
## Mains posées sur une caisse, pour la pousser ou (`crate_pull`) la tirer.
var crate_grip: bool = false
var crate_pull: bool = false
## Avancement (0 à 1) d'un lancer de couteau ; -1 hors lancer.
var throw_progress: float = -1.0
## Geste du lancer en cours, et objet tenu.
var throw_style: ThrowStyle = ThrowStyle.KNIFE
var throw_object: ThrowObject = ThrowObject.KNIFE
## Arme secondaire en main ; l'arme principale pend alors à sa bretelle
## 3 points, sur le flanc droit. Le changement est animé (`_update_weapon_switch`) :
## l'arme principale descend à la bretelle, puis le pistolet sort de l'étui
## (et l'inverse pour le rengainer).
var sidearm_drawn: bool = false:
	set(value):
		sidearm_drawn = value
		if _body == null:
			_sidearm_built = value
## Porte un bouclier balistique (dans le dos, ou levé : `shield_raised`).
var carries_shield: bool = false:
	set(value):
		if value == carries_shield:
			return
		carries_shield = value
		if _body:
			_rebuild()
## Porte un grappin : corde lovée et grappin accrochés au flanc gauche.
var carries_grapnel: bool = false:
	set(value):
		if value == carries_grapnel:
			return
		carries_grapnel = value
		if _body:
			_rebuild()
## Bouclier tenu devant soi, de la main gauche.
var shield_raised: bool = false
## Avancement (0 à 1) d'une poussée pour repousser un assaillant ; -1 hors poussée.
var shove_progress: float = -1.0
## Avancement (0 à 1) d'une défense (parade ou esquive) ; -1 hors défense.
var defend_progress: float = -1.0
var defend_move: DefendMove = DefendMove.PARRY
## Côté de l'esquive : 1 vers la droite, -1 vers la gauche.
var defend_side: float = 1.0
## Déséquilibré après une attaque parée ou esquivée.
var staggered: bool = false
## Point regardé (repère du monde) : la tête et les yeux s'y tournent.
## `Vector3.INF` : rien de particulier.
var look_target: Vector3 = Vector3.INF
## Garde : poings levés (sans arme) ou arme en travers de la poitrine,
## genoux fléchis. Un ennemi en alerte la lève face à un assaillant proche.
var guard_up: bool = false

var _body: Node3D
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
## Crâne : porte le visage et les couvre-chefs, à l'échelle de `SKULL_SCALE`.
var _skull: Node3D
## Milieu du cou : suit la moitié de la rotation de la tête (`_sync_skin`).
var _neck_mid: Node3D
## Étoffes du corps lisant les couleurs de sommet (`_shaded`).
var _shaded_cache: Dictionary = {}
## Os d'aide des genoux et des coudes : [pivot d'aide, pivot du bas].
var _joint_mids: Array = []
## Protection d'entrejambe de l'armure Multicam (`body_armor.glb`) : rabat
## qui pivote à sa charnière quand une cuisse se lève.
var _groin_guard: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D
var _ankle_l: Node3D
var _ankle_r: Node3D
var _phase: float = 0.0
var _rifle: Node3D
var _rifle_hold: Transform3D
var _rifle_slung: Transform3D
## Étape intermédiaire du geste : canon vers le bas devant la hanche droite.
var _rifle_sling_mid: Transform3D
## Positions de l'arme pendant le coup de crosse (armé, impact, accompagnement).
var _butt_keys: Array[Transform3D] = []
## 0 = arme en main, 1 = arme à la bretelle.
var _sling: float = 0.0
## Arme en main telle que construite (peut retarder sur `sidearm_drawn`
## pendant le changement d'arme), et sortie du pistolet (0 : dans l'étui,
## 1 : en main).
var _sidearm_built: bool = false
var _draw: float = 1.0
## Bouclier (null sans bouclier), sa position dans le dos (repère du torse) et
## sa levée (0 : dans le dos, 1 : devant).
var _shield: Node3D
## Silhouette et visage féminins (`OperatorProfile.body`).
var _female: bool = false
var _shield_back: Transform3D
var _shield_up: float = 0.0
var _hostage: float = 0.0
var _carry: float = 0.0
var _rifle_aim: Transform3D
var _rifle_prone: Transform3D
var _rifle_dropped: Transform3D
var _rifle_dropped_prone: Transform3D
## Position lissée de l'arme, avant le recul.
var _rifle_base: Transform3D
var _rifle_mag: Node3D
## Garde-main mobile du fusil à pompe en main (null pour les autres armes),
## et sa position de repos.
var _pump: Node3D
var _pump_rest: Vector3
## Arme à magasin tubulaire : rechargée cartouche par cartouche, sans
## chargeur qui sort ni qui tombe.
var _tube_fed: bool = false
var _hand_mag: Node3D
var _flash: Node3D
## Lampe de l'arme de poing (HK45) : cône de lumière, allumé par `lamp_on`.
var _lamp: SpotLight3D
## Lampe de l'arme allumée (visible seulement si l'arme qui la porte est en
## main).
var lamp_on: bool = false:
	set(value):
		lamp_on = value
		if is_instance_valid(_lamp):
			_lamp.visible = value
var _knife: Node3D
var _hand_grenade: Node3D
var _hatchet: Node3D
var _hand_smoke: Node3D
var _hand_pebble: Node3D
## Prise de la main gauche dans le repère de l'arme (garde-main, ou poignée
## du pistolet tenu à deux mains).
var _left_grip: Vector3 = LEFT_GRIP
var _lean: float = 0.0
## Montée à la corde : avancement du cycle (une unité par cycle) et dernière
## hauteur vue, pour caler le geste sur la montée réelle.
var _rope_climb: float = 0.0
var _rope_last_y: float = NAN
var _torso_yaw: float = 0.0
var _aim_weight: float = 0.0
var _aim_hold: float = 0.0
var _kneel: float = 0.0
var _crawl: float = 0.0
## Nage : poids de la pose (0 à terre, 1 allongé dans l'eau), phase des
## battements, pièces montrées dans l'eau seulement (masque, palmes).
var _swim: float = 0.0
var _swim_phase: float = 0.0
var _swim_parts: Array[Node3D] = []
## Changement de posture en cours : instants (0..1) et poses clés.
var _transition_times: Array[float] = []
var _transition_poses: Array = []
var _transition_time: float = 0.0
var _transition_duration: float = 0.0
var _shot_time: float = 10.0
var _hit_time: float = 10.0
## +1 si l'impact vient de face (le buste part en arrière), -1 de dos.
var _hit_push: float = 1.0
var _hit_side: float = 0.0
var _hit_strength: float = 1.0
var _stagger: float = 0.0
var _grip: float = 0.0
## Demi-cycle de marche du dernier bruit de pas.
var _last_step: int = 0
## Positions de l'arme pendant la poussée (contre la poitrine, puis en
## avant) et pendant la parade (horizontale devant le visage).
var _rifle_shove_chamber: Transform3D
var _rifle_shove_push: Transform3D
var _rifle_block: Transform3D
var _death_time: float = 0.0
var _death_prone: bool = false
var _death_twist: float = 0.0
var _death_forward: bool = false
var _grab_time: float = 0.0
var _mag_dropped: bool = false
## Pivots des bras : [épaule gauche, coude gauche, épaule droite, coude droit].
var _arm_joints: Array[Node3D] = []
## Squelette des membres d'un seul tenant (`_skinned_limb`) et pivots que
## suivent ses os, dans l'ordre des os.
var _skeleton: Skeleton3D
var _skin_pivots: Array[Node3D] = []
## Pivots dans l'ordre du calcul de leurs repères (`_build_chain`), indice
## de leur parent (-1 : enfant du corps) et place de chaque os.
var _chain: Array[Node3D] = []
var _chain_parents := PackedInt32Array()
var _bone_slots := PackedInt32Array()
## Plis du tissu au creux des articulations (`_update_folds`) : {"kind",
## "joint", "ridges"}.
var _folds: Array[Dictionary] = []
## Corpulence (1 : moyenne) et taille (échelle) : variées chez les gardes
## (`GUARD_BUILDS`), moyennes chez les opérateurs.
var _bulk: float = 1.0
var _height: float = 1.0
## Poses des bras (une rotation par pivot), indexées par `ArmPose`.
var _arm_poses: Array = []
## Phalanges de chaque main (gauche, droite) : 4 doigts × 2, puis le pouce.
var _fingers: Array = []
## Apparence d'un soldat ennemi, tirée au hasard (graine : chemin du nœud) ;
## vide pour un opérateur.
var _guard_look: Dictionary = {}
## Déplacement mesuré dans le repère du modèle (x : vers la droite, y : vers
## l'avant), lissé : sert à marcher à reculons ou en pas chassés.
var _motion := Vector2.ZERO
## Repère dans lequel le déplacement est mesuré (null : le monde) : le pont
## d'un engin en marche, pour que le soldat qui y marche n'ait pas l'allure
## de l'engin.
var motion_frame: Node3D
var _last_position := Vector3.INF
## Rotation sur place : vitesse de lacet mesurée (rad/s, positive vers la
## gauche), dernier lacet relevé, poids du piétinement (0 à 1) et phase des
## petits pas.
var _turn_rate: float = 0.0
var _last_yaw: float = NAN
var _turn_step: float = 0.0
var _pivot_phase: float = 0.0
## Lacet (rad/s) à partir duquel un opérateur arrêté piétine pour tourner.
const PIVOT_RATE := 0.5
var _pickup_time: float = 10.0
## Travail des mains en cours (`HandWork`), sur soi-même (soins) ; part de
## la pose (0 à 1) et dernier travail (pour revenir en douceur).
var hand_work: HandWork = HandWork.NONE
var self_care: bool = false
var _work: float = 0.0
var _work_kind: HandWork = HandWork.NONE
var _guard: float = 0.0
## Visage animé (absent sous un casque fermé : listes vides).
var _irises: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _blink_wait: float = 2.0
var _blink_time: float = 10.0
var _gaze_wait: float = 0.0
var _gaze_idle := Vector2.ZERO
var _gaze := Vector2.ZERO
## Yeux mi-clos (douleur), de 0 à 1.
var _squint: float = 0.0
## Hasard purement visuel (clignements, regard), séparé du générateur global
## pour ne pas changer les tirages du jeu (parade, précision…).
var _cosmetic := RandomNumberGenerator.new()
## Bouche : pivot des lèvres, posé sur la peau (ou la barbe) à l'axe.
var _mouth: Node3D
var _upper_lip: Node3D
var _lower_lip: Node3D
var _teeth: Node3D
var _mouth_inner: MeshInstance3D
## Hauteur de la bouche au repos (elle descend quand il crie).
var _mouth_rest_y: float = 0.0
var _mouth_inner_z: float = 0.0
## Expression : effort (frappe, lancer, escalade, caisse) et douleur (coup
## encaissé, prise, déséquilibre), de 0 à 1, visées puis lissées.
var effort: float = 0.0
var pain: float = 0.0
var _effort: float = 0.0
var _pain: float = 0.0
## Charge portée (0 : légère, 1 : lourde, ou un corps sur les épaules) : en
## courant, il grimace d'autant.
var burden: float = 0.0
## Visée (œil gauche fermé, sourcils froncés), grimace de la course chargée,
## cri (`shout`), lissés de 0 à 1.
var _aim_face: float = 0.0
var _strain: float = 0.0
var _shout: float = 0.0
var _shout_left: float = 0.0
var _curl := Vector2(0.4, 0.4)
var _time: float = 0.0

## Diffusion sous la peau. Coupée dans les portraits (`FacePortrait`) :
## Godot la refuse dans une vue à fond transparent.
var subsurface: bool = true

var _m_uniform: StandardMaterial3D
var _m_gear: StandardMaterial3D
var _m_boot: StandardMaterial3D
var _m_weapon: StandardMaterial3D
var _m_skin: StandardMaterial3D
var _m_team: StandardMaterial3D
var _m_lens: StandardMaterial3D
var _m_steel: StandardMaterial3D
var _m_helmet: StandardMaterial3D
var _m_top: StandardMaterial3D
## Tenue construite : `&"uniform"`, `&"suit"` (costume du civil, ou opérateur
## en costume-cravate) ou `&"casual"` ; `_civil` : l'une des deux dernières.
var _dress: StringName = &"uniform"
var _civil: bool = false
## Tenue Multicam (`GearCatalog.CLOTHING`) : détails des photos de référence
## (cache-cou, écussons, ceinturon de combat, gants renforcés…).
var _multicam: bool = false
## Tenue Multicam de reconnaissance (vidéo de référence) : Multicam sans
## plaques, harnais de poitrine, chèche, masque grillagé, sac d'assaut.
var _recon: bool = false
var _m_pants: StandardMaterial3D
var _m_hair: StandardMaterial3D
var _m_dark: StandardMaterial3D
var _m_red: StandardMaterial3D
var _m_white: StandardMaterial3D
var _m_scrim: StandardMaterial3D
var _m_grenade: StandardMaterial3D
var _m_smoke: StandardMaterial3D
var _m_smoke_band: StandardMaterial3D
var _m_pebble: StandardMaterial3D
var _m_wood: StandardMaterial3D
var _m_explosive: StandardMaterial3D
var _m_glove: StandardMaterial3D
## Coyote (rails, casque audio, chargeurs, étui) : noir hors tenue Multicam.
var _m_coyote: StandardMaterial3D
var _m_sole: StandardMaterial3D
var _m_eye: StandardMaterial3D
var _m_iris: StandardMaterial3D
var _m_lip: StandardMaterial3D
var _m_stubble: StandardMaterial3D
## Cheveux tondus (coupe militaire) : mi-peau, mi-cheveux.
var _m_buzz: StandardMaterial3D


func _ready() -> void:
	_build()


## Remplace le modèle construit par un nouveau, d'après `outfit`.
func _rebuild() -> void:
	var old := _body
	remove_child(old)
	old.free()
	_arm_joints.clear()
	_skeleton = null
	_skin_pivots.clear()
	_chain.clear()
	_swim_parts.clear()
	_folds.clear()
	_arm_poses.clear()
	_fingers.clear()
	_irises.clear()
	_lids.clear()
	_brows.clear()
	_mouth = null
	_neck_mid = null
	_groin_guard = null
	_joint_mids.clear()
	_shaded_cache.clear()
	_mouth_inner = null
	_shield = null
	_butt_keys.clear()
	_build()


func _build() -> void:
	_m_uniform = _cloth(uniform_color)
	_m_gear = _webbing(gear_color)
	_m_boot = _mat(boot_color, 0.7)
	_m_weapon = _mat(weapon_color, 0.45, 0.6)
	_m_skin = _skin_mat(skin_color)
	_m_helmet = _mat(helmet_color, 0.75)
	_m_top = _m_uniform
	_m_pants = _m_uniform
	_m_hair = _mat(GearCatalog.HAIR_COLORS[0], 0.9)
	if outfit:
		_m_top = _cloth(outfit.top_color, outfit.camo_of(&"top"))
		_m_pants = _cloth(outfit.pants_color, outfit.camo_of(&"pants"))
		_m_uniform = _m_top
		_m_gear = _webbing(outfit.vest_color, outfit.camo_of(&"vest"))
		_m_helmet = _mat(outfit.headwear_color, 0.75)
		if not outfit.camo_of(&"headwear").is_empty():
			_m_helmet.albedo_color = Color.WHITE
			_m_helmet.albedo_texture = GearCatalog.camo_texture(outfit.camo_of(&"headwear"))
			_m_helmet.uv1_triplanar = true
			_m_helmet.uv1_scale = Vector3.ONE * _camo_scale(outfit.camo_of(&"headwear"), 2.5)
		_m_skin = _skin_mat(GearCatalog.SKINS[outfit.skin])
		_m_hair = _mat(GearCatalog.HAIR_COLORS[outfit.hair_color], 0.9)
	_dress = &"suit" if civilian else (outfit.clothing if outfit else &"uniform")
	_civil = civilian or (outfit != null and outfit.is_civilian())
	_recon = _dress == &"recon"
	_multicam = _dress == &"multicam" or _recon
	if _dress == &"suit":
		_m_gear = _mat(Color(0.09, 0.06, 0.04), 0.45)
		_m_boot = _mat(Color(0.05, 0.04, 0.035), 0.35)
	elif _dress == &"casual":
		# Ceinture de cuir fauve, baskets de toile claire.
		_m_gear = _mat(Color(0.32, 0.2, 0.11), 0.6)
		_m_boot = _mat(Color(0.78, 0.78, 0.76), 0.85)
	elif _dress == &"diver":
		# Bottillons de néoprène noirs.
		_m_boot = _mat(Color(0.05, 0.05, 0.055), 0.8)
	_guard_look = _pick_guard_look() if outfit == null and not operator_helmet and not civilian else {}
	_female = outfit != null and outfit.body == &"female"
	var build: Array = GUARD_BUILDS.get(_guard_look.get("build", &"average"), GUARD_BUILDS[&"average"])
	_bulk = build[0]
	_height = build[1]
	if not _guard_look.is_empty():
		_m_skin = _skin_mat(GearCatalog.SKINS[_guard_look["skin"]])
		_m_hair = _mat(GearCatalog.HAIR_COLORS[_guard_look["hair_color"]], 0.9)
		_m_helmet = _cloth((uniform_color as Color).darkened(0.1)) if _guard_look["headwear"] == &"helmet" else _mat(_guard_look["headwear_color"], 0.85)
	_m_dark = _mat(Color(0.05, 0.05, 0.05), 0.4)
	_m_glove = _m_skin if _civil else _mat(Color(0.13, 0.13, 0.12), 0.8)
	_m_sole = _mat(Color(0.93, 0.93, 0.9) if _dress == &"casual" else Color(0.06, 0.06, 0.06), 0.9)
	_m_coyote = _mat(weapon_color, 0.45, 0.6)
	if _multicam:
		_m_glove = _mat(Color(0.4, 0.4, 0.29), 0.85)
		_m_boot = _mat(Color(0.42, 0.33, 0.22), 0.75)
		_m_sole = _mat(Color(0.12, 0.1, 0.08), 0.9)
		_m_coyote = _mat(Color(0.52, 0.45, 0.32), 0.7)
	_m_eye = _mat(Color(0.9, 0.9, 0.86), 0.3)
	_m_iris = _mat(Color(0.12, 0.08, 0.05), 0.2)
	_m_lip = _mat((_m_skin.albedo_color as Color).darkened(0.25).lerp(Color(0.6, 0.25, 0.22), 0.45 if _female else 0.25), 0.6)
	# Duvet : grain (couleur de sommet par facette) et bords fondus dans la
	# peau (alpha de sommet).
	_m_stubble = _mat((_m_skin.albedo_color as Color).lerp(_m_hair.albedo_color, 0.7), 0.95)
	_m_stubble.vertex_color_use_as_albedo = true
	_m_stubble.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_m_buzz = _mat((_m_skin.albedo_color as Color).lerp(_m_hair.albedo_color, 0.5), 0.95)
	_m_red = _mat(Color(0.75, 0.1, 0.08), 0.6)
	_m_white = _mat(Color(0.88, 0.88, 0.85), 0.8)
	# Toile de camouflage du tireur d'élite (filet, écharpe).
	_m_scrim = _cloth((_m_top.albedo_color as Color).lerp(Color(0.45, 0.42, 0.3), 0.5), outfit.camo if outfit else &"")
	_m_grenade = _mat(Color(0.2, 0.24, 0.16), 0.6, 0.2)
	_m_smoke = _mat(Color(0.42, 0.45, 0.4), 0.55, 0.3)
	_m_smoke_band = _mat(Color(0.9, 0.9, 0.85), 0.6, 0.0)
	_m_pebble = _mat(Color(0.45, 0.43, 0.4), 0.95, 0.0)
	_m_wood = _mat(Color(0.36, 0.2, 0.1), 0.7)
	_m_explosive = _mat(Color(0.62, 0.55, 0.38), 0.85)
	_m_team = _mat(team_color, 0.6)
	_m_team.emission_enabled = true
	_m_team.emission = team_color
	_m_team.emission_energy_multiplier = 0.4
	if _civil:
		# Pas d'écusson : il se fond dans l'étoffe.
		_m_team = _m_top
	_m_lens = _mat(Color(0.1, 0.5, 0.3), 0.15, 0.8)
	_m_steel = _mat(Color(0.72, 0.74, 0.78), 0.25, 0.9)

	_body = _pivot(self, Vector3.ZERO, "Body")
	# Un peu plus petite ; les articulations restent les mêmes (animations).
	_body.scale = Vector3.ONE * (FEMALE_SCALE if _female else 1.0) * _height
	_hips = _pivot(_body, Vector3(0.0, HIP_HEIGHT, 0.0), "Hips")
	_build_legs()
	_build_torso()
	_build_head()
	_build_rifle_and_arms()
	_build_shield()
	_build_grapnel()


func _process(delta: float) -> void:
	_animate_frame(delta)
	_update_groin_guard()
	_sync_skin()


## Pose de l'image : pivots du corps, de l'arme et du visage.
func _animate_frame(delta: float) -> void:
	# Dans l'éditeur : une seule pose, sans bruit de pas.
	if Engine.is_editor_hint():
		if _editor_posed:
			return
		_editor_posed = true
		silent = true
	_update_folds()
	_time += delta
	_shot_time += delta
	_update_weapon_switch(delta)
	_hit_time += delta
	_pickup_time += delta
	_aim_hold = maxf(_aim_hold - delta, 0.0)
	_animate_face(delta)
	_flash.visible = _shot_time < FLASH_DURATION and is_armed and not is_dead
	_conceal_primary()
	if climb_progress >= 0.0 and not is_dead:
		_animate_climb(delta)
		return
	if ladder_phase >= 0.0 and not is_dead:
		_animate_ladder(delta)
		return
	if rope_move != RopeMove.NONE and not is_dead:
		_animate_rope(delta)
		return
	if is_dead:
		_transition_duration = 0.0
		_animate_death(delta)
		return
	if is_changing_posture():
		# Une frappe interrompt la transition (l'opérateur se met à genoux).
		if strike_progress < 0.0:
			_animate_transition(delta)
			return
		_transition_duration = 0.0
	_animate_alive(delta)


## Vrai si l'arme est en main, prête à tirer.
func is_weapon_ready() -> bool:
	return is_armed and _sling <= 0.0 and not is_switching_weapon()


## Vrai pendant un changement d'arme (principale ↔ secondaire).
func is_switching_weapon() -> bool:
	return sidearm_drawn != _sidearm_built or (_sidearm_built and _draw < 1.0)


## Position de la bretelle visée : un changement d'arme vers le pistolet
## laisse d'abord pendre l'arme principale.
func _sling_goal() -> float:
	if not is_armed:
		return 0.0
	if sidearm_drawn and not _sidearm_built:
		return 1.0
	return 1.0 if weapon_slung else 0.0


## Enchaîne le changement d'arme : l'arme principale descend à la bretelle,
## le modèle passe au pistolet (l'arme principale reste pendue au même
## endroit), qui sort de l'étui ; à l'inverse, le pistolet rentre dans l'étui
## puis l'arme principale remonte de la bretelle.
func _update_weapon_switch(delta: float) -> void:
	if is_dead:
		return
	if sidearm_drawn == _sidearm_built:
		if _sidearm_built:
			_draw = move_toward(_draw, 1.0, delta / DRAW_TIME)
		return
	if sidearm_drawn:
		if _sling < 1.0 and is_armed:
			return
		_sidearm_built = true
		_rebuild()
		_draw = 0.0
		_sling = 1.0 if weapon_slung else 0.0
		_rifle_base = HOLSTER
		_rifle.transform = HOLSTER
		return
	_draw = move_toward(_draw, 0.0, delta / DRAW_TIME)
	if _draw > 0.0:
		return
	_sidearm_built = false
	_rebuild()
	_draw = 1.0
	_sling = 1.0
	_rifle_base = _rifle_slung
	_rifle.transform = _rifle_slung


## Vrai si l'arme principale se cache sous la veste : tenue civile et arme
## compacte (`GearCatalog.CONCEALABLE`).
func conceals_primary() -> bool:
	return _civil and outfit != null and GearCatalog.CONCEALABLE.has(outfit.primary)


## Arme principale compacte, en tenue civile : invisible une fois à la
## bretelle (sous la veste), ou pendue pendant que le pistolet est en main.
func _conceal_primary() -> void:
	if not conceals_primary():
		return
	if _sidearm_built:
		var slung := _torso.get_node_or_null(^"SlungPrimary") as Node3D
		if slung:
			slung.visible = false
	else:
		_rifle.visible = is_armed and _sling < 0.98


## Arme tenue en main (principale ou de poing), ou null : copiée par la vue
## à la première personne.
func held_weapon() -> Node3D:
	return _rifle if is_armed else null


## Prises de la main gauche et de la main droite, dans le repère de l'arme.
func weapon_grips() -> Array[Vector3]:
	return [_left_grip, RIGHT_GRIP]


## Matériaux de la manche et du gant.
func arm_materials() -> Array[Material]:
	return [_m_uniform, _m_glove]


## Vrai si les mains sont libres (arme à la bretelle, ou pas d'arme).
func is_weapon_slung() -> bool:
	return not is_armed or _sling >= 1.0


## Position de l'arme pendant le geste (0 = `base`, 1 = à la bretelle) :
## elle bascule canon vers le bas devant la hanche, puis passe sur le flanc.
func _sling_transform(base: Transform3D, amount: float) -> Transform3D:
	if amount <= 0.5:
		return base.interpolate_with(_rifle_sling_mid, smoothstep(0.0, 0.5, amount))
	return _rifle_sling_mid.interpolate_with(_rifle_slung, smoothstep(0.5, 0.8, amount))


## Position d'une main libre (repère du torse), avec balancement à la marche,
## ou en appui au sol quand l'opérateur est couché.
func _free_hand(side: float, prone: bool, s: float, c: float, moving: float, crawl: float) -> Vector3:
	if prone:
		var rest := Vector3(0.25 * side, 0.75, -0.15)
		var planted := Vector3(0.27 * side, 0.88 + 0.15 * s * -side, -0.16 + 0.07 * maxf(c * -side, 0.0))
		return rest.lerp(planted, crawl)
	return Vector3(FREE_HAND.x * side, FREE_HAND.y, FREE_HAND.z + 0.12 * s * moving * -side)


## Main du nageur (repère du torse) à l'instant `stroke` (0 à 1) du cycle
## de brasse ; à l'arrêt, bras écartés qui godillent.
func _swim_hand(side: float, stroke: float, moving: float) -> Vector3:
	var reach := Vector3(0.1 * side, 1.02, -0.1)
	var wide := Vector3(0.52 * side, 0.72, -0.12)
	var tuck := Vector3(0.14 * side, 0.52, -0.22)
	var hand: Vector3
	if stroke < 0.4:
		hand = reach.lerp(wide, smoothstep(0.0, 1.0, stroke / 0.4))
	elif stroke < 0.65:
		hand = wide.lerp(tuck, smoothstep(0.0, 1.0, (stroke - 0.4) / 0.25))
	else:
		hand = tuck.lerp(reach, smoothstep(0.0, 1.0, (stroke - 0.65) / 0.35))
	var scull := Vector3((0.42 + 0.06 * sin(TAU * stroke)) * side, 0.8, -0.12)
	return scull.lerp(hand, moving)


## Étendu au sol, face contre terre (chute en avant ou mort couché).
func is_face_down() -> bool:
	return _death_prone or _death_forward


## Bassin et tête du modèle, pour placer un corps porté ou déposé.
func hips_node() -> Node3D:
	return _hips


func head_node() -> Node3D:
	return _head


## Vrai pendant qu'il se couche ou se relève : l'unité ne doit ni bouger ni tirer.
func is_changing_posture() -> bool:
	return _transition_duration > 0.0


## Plongeon jusqu'à la position couchée (roulade), plus vif qu'en se
## couchant : envol, réception sur les mains, allongé.
func dive() -> void:
	if _body == null or is_dead:
		posture = Posture.PRONE
		return
	posture = Posture.PRONE
	_transition_time = 0.0
	_transition_duration = DIVE_TIME
	_transition_times = [0.0, 0.35, 0.7, 1.0]
	_transition_poses = [_current_pose(), POSE_DIVE_AIR, POSE_DIVE_LAND, POSE_PRONE]


func _start_transition(from: Posture, to: Posture) -> void:
	_transition_time = 0.0
	_transition_poses = [_current_pose()]
	if to == Posture.PRONE:
		if from == Posture.CROUCHED:
			_transition_duration = GO_PRONE_FROM_CROUCH_TIME
			_transition_times = [0.0, 0.3, 0.65, 1.0]
		else:
			_transition_duration = GO_PRONE_TIME
			_transition_times = [0.0, 0.35, 0.7, 1.0]
		_transition_poses.append_array([POSE_KNEES, POSE_ALL_FOURS, POSE_PRONE])
	elif to == Posture.CROUCHED:
		_transition_duration = GET_UP_TO_CROUCH_TIME
		_transition_times = [0.0, 0.45, 1.0]
		_transition_poses.append_array([POSE_ALL_FOURS, POSE_KNEEL])
		_kneel = 1.0
	else:
		_transition_duration = GET_UP_TIME
		_transition_times = [0.0, 0.35, 0.7, 1.0]
		_transition_poses.append_array([POSE_ALL_FOURS, POSE_KNEEL, POSE_STAND])


## Pose actuelle du modèle, au format des poses clés de transition, pour
## partir de là où il en est (en marche, en pleine transition…).
func _current_pose() -> Array[float]:
	var hips := _body.transform * _hips.position
	var lying := clampf(-_body.rotation.x / (PI / 2.0), 0.0, 1.0)
	return [_body.rotation.x, hips.y, hips.z, _leg_l.rotation.x, _leg_r.rotation.x,
			_knee_l.rotation.x, _knee_r.rotation.x, _lean, _head.rotation.x,
			-_leg_l.rotation.z, 0.0, lying]


## Se coucher : à genoux, main gauche au sol, puis allongé ; se relever :
## l'inverse. Le bassin est placé dans le repère de l'unité, de sorte qu'il ne
## saute pas quand le corps bascule autour des pieds.
func _animate_transition(delta: float) -> void:
	_transition_time += delta
	var t := clampf(_transition_time / _transition_duration, 0.0, 1.0)
	var index := 1
	while index < _transition_times.size() - 1 and t > _transition_times[index]:
		index += 1
	var from_t := _transition_times[index - 1]
	var weight := smoothstep(0.0, 1.0, (t - from_t) / (_transition_times[index] - from_t))
	var from: Array = _transition_poses[index - 1]
	var to: Array = _transition_poses[index]
	var pose: Array[float] = []
	for i in from.size():
		pose.append(lerpf(from[i], to[i], weight))
	var pitch := pose[0]
	_body.rotation = Vector3(pitch, 0.0, 0.0)
	_hips.position.y = HIP_HEIGHT
	_hips.rotation.y = 0.0
	_body.position = Vector3(0.0, pose[1], pose[2]) - Basis(Vector3.RIGHT, pitch) * Vector3(0.0, HIP_HEIGHT, 0.0)
	_leg_l.rotation = Vector3(pose[3], 0.0, -pose[9])
	_leg_r.rotation = Vector3(pose[4], 0.0, pose[9])
	_knee_l.rotation.x = pose[5]
	_knee_r.rotation.x = pose[6]
	# Pieds à plat par rapport au sol, puis pointes tendues une fois allongé.
	var lying := clampf(-pitch / (PI / 2.0), 0.0, 1.0)
	_ankle_l.rotation.x = lerpf(clampf(-(pitch + pose[3] + pose[5]), ANKLE_MIN, ANKLE_MAX), ANKLE_MIN, lying)
	_ankle_r.rotation.x = lerpf(clampf(-(pitch + pose[4] + pose[6]), ANKLE_MIN, ANKLE_MAX), ANKLE_MIN, lying)
	_lean = pose[7]
	_torso_yaw = 0.0
	_torso.rotation = Vector3(_lean, 0.0, 0.0)
	_head.rotation = Vector3(pose[8], 0.0, 0.0)
	_crawl = 0.0
	_aim_weight = 0.0

	# Arme tenue de la main droite ; la main gauche se pose au sol sous l'épaule.
	var rifle_weight := pose[11]
	var rifle_target := _rifle_hold.interpolate_with(_rifle_prone, rifle_weight)
	_rifle_base = _rifle_base.interpolate_with(rifle_target, 1.0 - exp(-14.0 * delta))
	_rifle.transform = _rifle_base
	var shoulder := _arm_joints[0].global_position
	var ground := _torso.to_local(Vector3(shoulder.x, global_position.y + 0.05, shoulder.z) - global_basis.z * 0.05)
	var hand := pose[10]
	var left: Vector3
	var right: Vector3
	if is_armed:
		left = _rifle.transform * _left_grip.lerp(LEFT_GRIP_PRONE, rifle_weight)
		right = _rifle.transform * RIGHT_GRIP
	else:
		left = _arm_poses_hand(-1.0)
		right = _arm_poses_hand(1.0)
		var right_shoulder := _arm_joints[2].global_position
		right = right.lerp(_torso.to_local(Vector3(right_shoulder.x, global_position.y + 0.05, right_shoulder.z)), hand)
	left = left.lerp(ground, hand)
	var target := _solve_arms(left, right, ARM_POLE.lerp(PRONE_ELBOW_POLE, rifle_weight))
	var arm_blend := 1.0 - exp(-25.0 * delta)
	for i in _arm_joints.size():
		_arm_joints[i].quaternion = _arm_joints[i].quaternion.slerp(target[i], arm_blend)
	_knife.visible = false
	_hand_grenade.visible = false
	_hand_smoke.visible = false
	_hatchet.visible = false
	_hand_pebble.visible = false
	_update_magazines()
	_animate_fingers(Vector2(lerpf(0.95, 0.1, hand), 1.0) if is_armed else Vector2(lerpf(0.35, 0.1, hand), lerpf(0.35, 0.1, hand)), delta)
	if t >= 1.0:
		_transition_duration = 0.0


## Position de la main quand le bras pend le long du corps (repère du torse).
func _arm_poses_hand(side: float) -> Vector3:
	return Vector3(0.29 * side, 0.0, -0.03)


## Ramassage d'un objet au sol : genoux fléchis, buste penché, une main
## (la gauche si l'arme est en main) descend jusqu'au sol puis remonte.
func play_pickup() -> void:
	_pickup_time = 0.0


## Vrai pendant le geste de ramassage.
func is_picking_up() -> bool:
	return _pickup_time < PICKUP_DURATION


## Tir : recul de l'arme, flash de bouche, arme épaulée quelques instants.
func play_shot() -> void:
	_shot_time = 0.0
	_aim_hold = AIM_HOLD
	_flash.rotation.z = randf() * TAU
	_flash.scale = Vector3.ONE * randf_range(0.7, 1.2)


## Impact : le buste et la tête encaissent le choc. `from` (position dans le
## monde du tireur) oriente la réaction ; sans elle, le choc vient de face.
## `strength` amplifie la réaction (coup, poussée).
func play_hit(from: Vector3 = Vector3.INF, strength: float = 1.0) -> void:
	_hit_time = 0.0
	_hit_strength = strength
	_hit_push = 1.0
	_hit_side = randf_range(-1.0, 1.0)
	if from != Vector3.INF and is_inside_tree():
		var local := to_local(from)
		_hit_push = 1.0 if local.z < 0.0 else -1.0
		_hit_side = clampf(-local.x, -1.0, 1.0)


func _animate_alive(delta: float) -> void:
	_measure_motion(delta)
	var walk := clampf(move_ratio, 0.0, 2.0)
	var moving := minf(walk, 1.0)
	var prone := posture == Posture.PRONE
	if prone:
		_phase += delta * walk * CRAWL_PHASE_RATE
	elif crate_grip:
		# Cadence liée à la distance parcourue ; à reculons pour tirer.
		_phase += delta * walk * CRATE_PHASE_RATE * (-1.0 if crate_pull else 1.0)
	else:
		_phase += delta * (5.0 + 3.5 * walk) * moving * (-1.0 if _backward() > 0.5 else 1.0)
	# Nage : allongé à la surface, les jambes battent même à l'arrêt.
	_swim = move_toward(_swim, 1.0 if swimming else 0.0, delta * 2.5)
	var swim := smoothstep(0.0, 1.0, _swim)
	if swim > 0.0:
		_swim_phase += delta * (2.5 + 4.0 * moving)
	for part in _swim_parts:
		part.visible = _swim > 0.5
	if _swim < 0.5:
		_play_steps(walk, moving, prone)
	_crawl = move_toward(_crawl, 1.0 if prone and walk > 0.02 else 0.0, delta * 4.0)
	var crawl := smoothstep(0.0, 1.0, _crawl)
	var blend := 1.0 - exp(-10.0 * delta)
	var s := sin(_phase)
	var c := cos(_phase)
	var swing := 0.55 * moving + 0.25 * maxf(walk - 1.0, 0.0)
	_sling = move_toward(_sling, _sling_goal(), delta / SLING_TIME)
	# Attaque au corps à corps : élan vers l'avant, puis retour.
	# Prise par derrière (étranglement, égorgement).
	var grapple := strike_progress >= 0.0 and (strike_move == StrikeMove.CHOKE or strike_move == StrikeMove.THROAT_CUT)
	var strike := 0.0
	if strike_progress >= 0.0 and not grapple:
		strike = sin(PI * clampf(strike_progress, 0.0, 1.0))
	# Sans couteau : coup de crosse (arme en main), uppercut ou coup de pied.
	var unarmed_strike := strike_progress >= 0.0 and not strike_with_knife and not grapple
	var butt := unarmed_strike and strike_move == StrikeMove.BUTT_STRIKE and is_armed
	var kick: Dictionary = {}
	var move: Dictionary = {}
	if unarmed_strike and posture == Posture.STANDING:
		kick = KICKS.get(strike_move, {})
		move = MOVES.get(strike_move, {})
	var uppercut := unarmed_strike and kick.is_empty() and move.is_empty() and not butt
	var throwing := throw_progress >= 0.0 and strike_progress < 0.0
	var throw_t := clampf(throw_progress, 0.0, 1.0)
	var toss: Dictionary = THROWS[throw_style] if throwing else {}
	var released := throwing and throw_t >= throw_release(throw_style)
	var punch_t := clampf(strike_progress, 0.0, 1.0)
	var hip_yaw := 0.0
	var side_lean := 0.0
	var kick_torso_yaw := 0.0
	var reloading := reload_progress >= 0.0 and is_armed
	var wants_aim := is_armed and (aiming or _aim_hold > 0.0) and strike == 0.0 and not grapple and not grabbed and not throwing and not reloading and _sling <= 0.0
	_aim_weight = move_toward(_aim_weight, 1.0 if wants_aim else 0.0, delta * 5.0)
	var aim := 0.0 if prone else smoothstep(0.0, 1.0, _aim_weight)
	var hit := _hit_weight()

	# Cibles selon la posture (x = jambe gauche, y = jambe droite).
	var hips_y := HIP_HEIGHT + absf(s) * 0.03 * moving
	var thigh := Vector2(s * swing, -s * swing)
	var knee := Vector2(-maxf(-c, 0.0) * swing * 1.6, -maxf(c, 0.0) * swing * 1.6)
	var spread := Vector2.ZERO
	var twist := Vector2.ZERO
	var body_yaw := 0.0
	var chest_roll := s * 0.10 * moving
	var chest_turn := 0.0
	var lean := -0.12 * maxf(walk - 1.0, 0.0)
	var body_pitch := 0.0
	var body_pos := Vector3.ZERO
	var head_pitch := 0.0
	var sitting := seated and posture == Posture.CROUCHED
	_kneel = move_toward(_kneel, 1.0 if posture == Posture.CROUCHED and walk < 0.05 and not sitting else 0.0, delta * 4.0)
	match posture:
		Posture.CROUCHED:
			# En mouvement : marche accroupie ; à l'arrêt : un genou à terre.
			var k := smoothstep(0.0, 1.0, _kneel)
			var half := swing * 0.5
			var crouch_thigh := Vector2(1.0 + s * half, 1.0 - s * half)
			var crouch_knee := Vector2(-1.9 - maxf(-c, 0.0) * half * 1.6, -1.9 - maxf(c, 0.0) * half * 1.6)
			hips_y = lerpf(0.56 + absf(s) * 0.02 * moving, 0.52, k)
			thigh = crouch_thigh.lerp(Vector2(1.45, -0.1), k)
			# Genou arrière au sol, tibia remontant vers la cheville (orteils
			# repliés, pointe au sol : `_tuck_rear_foot`).
			knee = crouch_knee.lerp(Vector2(-1.45, KNEEL_REAR_KNEE), k)
			lean = lerpf(-0.4, -0.12, k)
			head_pitch = lerpf(0.3, 0.12, k)
		Posture.PRONE:
			# Sur les coudes, jambes écartées. Reptation en diagonale : le
			# coude gauche avance pendant que le genou droit remonte sur le
			# côté (la jambe pivote sur son axe pour rester à plat au sol),
			# puis l'inverse. Épaules et bassin ondulent, le corps avance par
			# poussées et se fait plus bas.
			var up_l := 0.5 * (1.0 - s)
			var up_r := 0.5 * (1.0 + s)
			body_pitch = -PI / 2.0
			body_pos = PRONE_BODY_POS + Vector3(0.0, 0.0, -0.04 * sin(2.0 * _phase) * crawl)
			lean = PRONE_CHEST - 0.08 * crawl
			head_pitch = PRONE_HEAD + 0.1 * crawl
			twist = Vector2(PI / 2.0, -PI / 2.0) * crawl
			thigh = Vector2(0.12 + 0.9 * up_l, 0.12 + 0.9 * up_r) * crawl
			knee = Vector2(-1.3 * up_l, -1.3 * up_r) * crawl
			spread = Vector2(-0.12, 0.12) * (1.0 - crawl)
			body_yaw = 0.05 * s * crawl
			chest_roll = 0.1 * s * crawl
			chest_turn = 0.12 * s * crawl
			hips_y = HIP_HEIGHT
	if swim > 0.0:
		var flutter := sin(_swim_phase * 2.0)
		body_pitch = lerpf(body_pitch, -PI / 2.0 + SWIM_PITCH, swim)
		body_pos = body_pos.lerp(PRONE_BODY_POS + Vector3(0.0, 0.02 * sin(_swim_phase), 0.0), swim)
		hips_y = lerpf(hips_y, HIP_HEIGHT, swim)
		lean = lerpf(lean, SWIM_CHEST, swim)
		head_pitch = lerpf(head_pitch, SWIM_HEAD, swim)
		thigh = thigh.lerp(Vector2(0.06 + 0.28 * flutter, 0.06 - 0.28 * flutter), swim)
		knee = knee.lerp(Vector2(-0.12 - 0.35 * maxf(flutter, 0.0), -0.12 - 0.35 * maxf(-flutter, 0.0)), swim)
		spread = spread.lerp(Vector2(-0.06, 0.06), swim)
		twist = twist.lerp(Vector2.ZERO, swim)
		body_yaw = lerpf(body_yaw, 0.04 * sin(_swim_phase), swim)
		chest_roll = lerpf(chest_roll, 0.0, swim)
		chest_turn = lerpf(chest_turn, 0.0, swim)
	if sitting:
		hips_y = SEAT_HIPS
		body_pos = Vector3(0.0, 0.0, SEAT_BACK)
		thigh = Vector2(PI / 2.0, PI / 2.0)
		knee = Vector2(-PI / 2.0, -PI / 2.0)
		spread = Vector2(-0.1, 0.1)
		lean = -0.04
		head_pitch = 0.08
		chest_roll = 0.0
	# Ramassage : flexion des genoux et buste penché, au plus bas à mi-geste.
	var pickup := 0.0
	if is_picking_up() and not prone:
		pickup = sin(PI * _pickup_time / PICKUP_DURATION)
		var dip := (0.42 if posture == Posture.STANDING else 0.1) * pickup
		hips_y -= dip
		thigh += Vector2.ONE * _knee_bend(dip)
		knee -= Vector2.ONE * 2.0 * _knee_bend(dip)
		lean -= 0.85 * pickup
		head_pitch += 0.35 * pickup
	# Travail des mains : buste penché vers l'ouvrage (la charge au sol, le
	# blessé ou son propre bras).
	if hand_work != HandWork.NONE:
		_work_kind = hand_work
	_work = move_toward(_work, 1.0 if hand_work != HandWork.NONE and not prone and not is_dead else 0.0, delta * WORK_RATE)
	var work := smoothstep(0.0, 1.0, _work) if not prone else 0.0
	if work > 0.0:
		var planting := _work_kind == HandWork.PLANT
		lean -= (0.55 if planting else 0.2) * work
		head_pitch += (0.35 if planting else 0.25) * work
	# Boiterie : la jambe droite porte mal, la hanche plonge à chaque appui.
	if limp > 0.0 and not prone and moving > 0.05:
		var hobble := maxf(-s, 0.0) * limp * moving
		hips_y -= 0.07 * hobble
		chest_roll += 0.16 * hobble
		knee.y *= 1.0 - 0.6 * limp
	# Garde : poids sur l'avant des pieds, genoux souples, léger rebond ;
	# poings levés sans arme, arme en travers de la poitrine avec.
	_guard = move_toward(_guard, 1.0 if guard_up and not prone and (not is_armed or _sling < 0.5) else 0.0, delta * 4.0)
	var guard := smoothstep(0.0, 1.0, _guard)
	if guard > 0.0:
		var bounce := (0.05 + 0.015 * sin(_time * 6.0) * (1.0 - moving)) * guard
		hips_y -= bounce
		thigh += Vector2.ONE * _knee_bend(bounce)
		knee -= Vector2.ONE * 2.0 * _knee_bend(bounce)
		lean -= 0.12 * guard
		head_pitch += 0.12 * guard
	# Pas chassés quand il est déplacé de côté (esquive, poussée) : la jambe
	# du côté du mouvement s'ouvre, l'autre la rejoint.
	var strafe := _sideways()
	if strafe > 0.0 and not prone and posture == Posture.STANDING:
		var lead := signf(_motion.x)
		var open := 0.22 * maxf(s, 0.0) * strafe
		var close := 0.08 * maxf(-s, 0.0) * strafe
		thigh = thigh.lerp(Vector2(0.08, 0.08), strafe)
		knee = knee.lerp(Vector2(-0.45 * maxf(c, 0.0), -0.45 * maxf(-c, 0.0)), strafe)
		if lead > 0.0:
			spread = Vector2(-close, open)
		else:
			spread = Vector2(-open, close)
	# Épauler redresse le buste.
	lean = lerpf(lean, -0.05, aim)
	if butt:
		lean += sample_keys(BUTT_LEAN, punch_t)
		if posture == Posture.STANDING:
			var dip := sample_keys(BUTT_DIP, punch_t)
			var bend := acos(clampf((THIGH_LENGTH + SHIN_LENGTH - dip) / (THIGH_LENGTH + SHIN_LENGTH), -1.0, 1.0))
			hips_y -= dip
			thigh += Vector2(bend, bend)
			knee -= Vector2(2.0 * bend, 2.0 * bend)
		body_pos.z += sample_keys(BUTT_LUNGE, punch_t)
	elif uppercut:
		lean += sample_keys(UPPERCUT_LEAN, punch_t)
		if posture == Posture.STANDING:
			# Flexion des genoux : le bassin descend, les pieds restent au sol.
			var dip := sample_keys(UPPERCUT_DIP, punch_t)
			var bend := acos(clampf((THIGH_LENGTH + SHIN_LENGTH - dip) / (THIGH_LENGTH + SHIN_LENGTH), -1.0, 1.0))
			hips_y -= dip
			thigh += Vector2(bend, bend)
			knee -= Vector2(2.0 * bend, 2.0 * bend)
		body_pos.z += sample_keys(UPPERCUT_LUNGE, punch_t)
	elif not kick.is_empty():
		# Jambe d'appui (gauche) fléchie, jambe droite qui frappe.
		var dip := sample_keys(kick["dip"], punch_t)
		var bend := acos(clampf((THIGH_LENGTH + SHIN_LENGTH - dip) / (THIGH_LENGTH + SHIN_LENGTH), -1.0, 1.0))
		hips_y -= dip
		thigh = Vector2(thigh.x + bend, sample_keys(kick["thigh_x"], punch_t))
		knee = Vector2(knee.x - 2.0 * bend, sample_keys(kick["knee"], punch_t))
		spread.y = sample_keys(kick["thigh_z"], punch_t)
		lean += sample_keys(kick["lean"], punch_t)
		body_pos.z += sample_keys(kick["lunge"], punch_t)
		hip_yaw = sample_keys(kick["hip_yaw"], punch_t)
		side_lean = sample_keys(kick["side_lean"], punch_t)
		kick_torso_yaw = sample_keys(kick["torso_yaw"], punch_t)
	elif not move.is_empty():
		var dip := _track(move, "dip", punch_t)
		hips_y -= dip
		thigh += Vector2.ONE * _knee_bend(dip)
		knee -= Vector2.ONE * 2.0 * _knee_bend(dip)
		if move.has("thigh_r"):
			thigh.y = sample_keys(move["thigh_r"], punch_t)
			knee.y = sample_keys(move["knee_r"], punch_t)
		if move.has("thigh_l"):
			thigh.x = sample_keys(move["thigh_l"], punch_t) + _knee_bend(dip)
			knee.x = sample_keys(move["knee_l"], punch_t) - 2.0 * _knee_bend(dip)
		if move.has("spread_r"):
			spread.y = sample_keys(move["spread_r"], punch_t)
		lean += _track(move, "lean", punch_t)
		head_pitch += _track(move, "head", punch_t)
		body_pos.z += _track(move, "lunge", punch_t)
		hip_yaw = _track(move, "hip_yaw", punch_t)
		side_lean = _track(move, "side_lean", punch_t)
		kick_torso_yaw = _track(move, "torso_yaw", punch_t)
	elif grapple:
		var choke := strike_move == StrikeMove.CHOKE
		lean += sample_keys(CHOKE_LEAN if choke else CUT_LEAN, punch_t)
		var dip := sample_keys(CHOKE_DIP if choke else CUT_DIP, punch_t)
		hips_y -= dip
		thigh += Vector2.ONE * _knee_bend(dip)
		knee -= Vector2.ONE * 2.0 * _knee_bend(dip)
	elif throwing:
		if posture == Posture.STANDING:
			var dip := _track(toss, "dip", throw_t)
			hips_y -= dip
			thigh += Vector2.ONE * _knee_bend(dip)
			knee -= Vector2.ONE * 2.0 * _knee_bend(dip)
			if toss.has("thigh_l"):
				thigh.x = sample_keys(toss["thigh_l"], throw_t)
				knee.x = sample_keys(toss["knee_l"], throw_t)
			if toss.has("thigh_r"):
				thigh.y = sample_keys(toss["thigh_r"], throw_t)
				knee.y = sample_keys(toss["knee_r"], throw_t)
			body_pos.z += _track(toss, "lunge", throw_t)
		lean += _track(toss, "lean", throw_t)
		head_pitch += _track(toss, "head", throw_t)
	else:
		lean += -0.35 * strike
	var shake := 0.0
	if grabbed:
		# Tiré en arrière, il se débat de moins en moins et fléchit.
		_grab_time += delta
		var weak := clampf(_grab_time / 2.5, 0.0, 1.0)
		var dip := 0.03 + 0.1 * weak
		lean += 0.18
		head_pitch -= 0.45
		hips_y -= dip
		thigh += Vector2.ONE * _knee_bend(dip)
		knee -= Vector2.ONE * 2.0 * _knee_bend(dip)
		shake = sin(_grab_time * 23.0) * 0.07 * (1.0 - 0.6 * weak)
	# Poussée, parade, esquive, déséquilibre.
	var shove := shove_progress >= 0.0 and strike_progress < 0.0
	var shove_t := clampf(shove_progress, 0.0, 1.0)
	var defend := defend_progress >= 0.0 and strike_progress < 0.0
	var defend_w := 0.0
	if defend:
		defend_w = smoothstep(0.0, 1.0, minf(defend_progress / 0.2, 1.0)) * smoothstep(0.0, 1.0, minf((1.0 - defend_progress) / 0.35, 1.0))
	var parry := defend and defend_move == DefendMove.PARRY
	var dodge := defend and defend_move == DefendMove.DODGE
	var block := parry and is_armed and _sling < 0.5
	if shove:
		lean += sample_keys(SHOVE_LEAN, shove_t)
		body_pos.z += sample_keys(SHOVE_LUNGE, shove_t)
	if parry:
		lean += 0.12 * defend_w
		head_pitch += 0.15 * defend_w
	elif dodge:
		var duck := 0.14 * defend_w
		hips_y -= duck
		thigh += Vector2.ONE * _knee_bend(duck)
		knee -= Vector2.ONE * 2.0 * _knee_bend(duck)
		lean -= 0.25 * defend_w
		side_lean -= 0.3 * defend_side * defend_w
	_stagger = move_toward(_stagger, 1.0 if staggered else 0.0, delta * 5.0)
	var stagger := smoothstep(0.0, 1.0, _stagger)
	if stagger > 0.0:
		# Il recule d'un demi-pas, buste en arrière, et vacille.
		lean += 0.3 * stagger
		head_pitch -= 0.25 * stagger
		hips_y -= 0.06 * stagger
		thigh += Vector2.ONE * _knee_bend(0.06 * stagger)
		knee -= Vector2.ONE * 2.0 * _knee_bend(0.06 * stagger)
		body_pos.z += 0.12 * stagger
		# Le pied droit recule pour rattraper l'équilibre.
		thigh.y -= 0.35 * stagger
		knee.y -= 0.25 * stagger
		shake += sin(_time * 7.0) * 0.1 * stagger
	# Caisse : buste penché en avant pour pousser, en arrière pour tirer,
	# genoux fléchis.
	_grip = move_toward(_grip, 1.0 if crate_grip else 0.0, delta * 4.0)
	var grip := smoothstep(0.0, 1.0, _grip)
	if grip > 0.0:
		# Pas courts et appuyés : la jambe qui avance dans le sens du
		# déplacement (en avant pour pousser, en arrière pour tirer) lève le
		# genou, l'autre pousse au sol.
		var stride := minf(walk * 6.0, 1.0)
		var base := CRATE_PULL_THIGH if crate_pull else CRATE_PUSH_THIGH
		var crate_thigh := Vector2(base + s * CRATE_STRIDE * stride, base - s * CRATE_STRIDE * stride)
		var crate_knee := Vector2(-maxf(c, 0.0), -maxf(-c, 0.0)) * CRATE_KNEE_LIFT * stride
		thigh = thigh.lerp(crate_thigh, grip)
		knee = knee.lerp(crate_knee, grip)
		hips_y += absf(s) * 0.02 * stride * grip
		var crouch := (0.1 if crate_pull else 0.06) * grip
		lean += (0.12 if crate_pull else -0.38) * grip
		head_pitch += (0.1 if crate_pull else -0.15) * grip
		hips_y -= crouch
		thigh += Vector2.ONE * _knee_bend(crouch)
		knee -= Vector2.ONE * 2.0 * _knee_bend(crouch)
	# Rotation sur place : petits pas alternés dans le sens du virage, les
	# épaules en avance et le bassin en retard ; accroupi, il pivote sur le
	# genou à terre (seul le pied avant se décale) ; couché, il se décale
	# sur les coudes. Les pieds se reposent à plat quand il s'arrête.
	var pivoting := absf(_turn_rate) > PIVOT_RATE and moving < 0.15 and not sitting and swim <= 0.0 \
			and grip <= 0.0 and strike == 0.0 and not throwing and not grabbed
	_turn_step = move_toward(_turn_step, 1.0 if pivoting else 0.0, delta * 6.0)
	var pivot := smoothstep(0.0, 1.0, _turn_step)
	var pivot_lead := 0.0
	var pivot_head := 0.0
	if pivot > 0.0:
		var turn_dir := signf(_turn_rate)
		_pivot_phase += delta * clampf(absf(_turn_rate) * 2.5, 4.0, 9.0)
		var step_s := sin(_pivot_phase)
		var lift := Vector2(maxf(step_s, 0.0), maxf(-step_s, 0.0))
		match posture:
			Posture.STANDING:
				thigh += lift * 0.32 * pivot
				knee -= lift * 0.65 * pivot
				# Le pied levé s'écarte et se pose tourné vers le virage.
				spread += Vector2(-lift.x, lift.y) * 0.08 * pivot
				twist += lift * 0.3 * turn_dir * pivot
				hips_y -= 0.015 * absf(step_s) * pivot
				hip_yaw -= 0.1 * turn_dir * pivot
				pivot_lead = 0.14 * turn_dir * pivot
				pivot_head = 0.22 * turn_dir * pivot
			Posture.CROUCHED:
				var front := lift.x * pivot
				thigh.x += 0.2 * front
				knee.x -= 0.3 * front
				twist.x += 0.25 * turn_dir * front
				hip_yaw -= 0.06 * turn_dir * pivot
				pivot_lead = 0.1 * turn_dir * pivot
				pivot_head = 0.18 * turn_dir * pivot
			Posture.PRONE:
				body_yaw += 0.05 * step_s * pivot
				chest_turn += 0.06 * step_s * pivot
				thigh += lift * 0.25 * pivot
				knee -= lift * 0.5 * pivot
	lean += 0.4 * hit * _hit_push * _hit_strength
	head_pitch += 0.12 * aim - 0.4 * hit * _hit_push * _hit_strength
	if not prone:
		hips_y -= 0.05 * hit

	_body.rotation.x = lerp_angle(_body.rotation.x, body_pitch, blend)
	# Couché, l'axe Z local du corps est vertical : sa rotation fait onduler
	# le bassin.
	_body.rotation.z = lerp_angle(_body.rotation.z, body_yaw, blend)
	# Les frappes sont rapides : le corps suit les clés presque sans retard.
	var limbs := 1.0 - exp(-30.0 * delta) if unarmed_strike or grapple or grabbed or shove or defend or throwing else blend
	_body.position = _body.position.lerp(body_pos, limbs)
	_hips.position.y = lerpf(_hips.position.y, hips_y, limbs)
	# Pivot sur le pied d'appui pendant un coup de pied.
	_hips.rotation.y = lerp_angle(_hips.rotation.y, hip_yaw, limbs)
	_leg_l.rotation.x = lerp_angle(_leg_l.rotation.x, thigh.x, limbs)
	_leg_r.rotation.x = lerp_angle(_leg_r.rotation.x, thigh.y, limbs)
	_leg_l.rotation.z = lerp_angle(_leg_l.rotation.z, spread.x, limbs)
	_leg_r.rotation.z = lerp_angle(_leg_r.rotation.z, spread.y, limbs)
	_leg_l.rotation.y = lerp_angle(_leg_l.rotation.y, twist.x, blend)
	_leg_r.rotation.y = lerp_angle(_leg_r.rotation.y, twist.y, blend)
	_knee_l.rotation.x = lerp_angle(_knee_l.rotation.x, knee.x, limbs)
	_knee_r.rotation.x = lerp_angle(_knee_r.rotation.x, knee.y, limbs)
	if prone or _swim > 0.5:
		# Pointes de pied tendues vers l'arrière.
		_ankle_l.rotation.x = lerpf(_ankle_l.rotation.x, ANKLE_MIN, blend)
		_ankle_r.rotation.x = lerpf(_ankle_r.rotation.x, ANKLE_MIN, blend)
	else:
		_level_feet()
		_tuck_rear_foot()
		if not kick.is_empty():
			_ankle_r.rotation.x = sample_keys(kick["ankle"], punch_t)
	# Respiration au repos, balancement en marche, choc des impacts.
	var breath := sin(_time * 1.8) * 0.012
	var fast := 1.0 - exp(-18.0 * delta)
	_lean = lerpf(_lean, lean + breath, fast)
	# Debout, `_torso_yaw` tourne le buste ; couché, il le fait rouler.
	var punch_twist := kick_torso_yaw
	if uppercut:
		punch_twist = sample_keys(UPPERCUT_TWIST, punch_t)
	elif butt:
		punch_twist = sample_keys(BUTT_TWIST, punch_t)
	elif throwing:
		punch_twist = _track(toss, "torso_yaw", throw_t)
	_torso_yaw = lerp_angle(_torso_yaw, chest_roll * (1.0 - aim) + AIM_TWIST * aim + punch_twist + pivot_lead * (1.0 - aim), limbs)
	_torso.rotation = Vector3(_lean, _torso_yaw, 0.12 * hit * _hit_side + chest_turn + side_lean + shake)
	var head_yaw := sin(_time * 0.6) * 0.25 * (1.0 - moving) * (1.0 - aim) - AIM_TWIST * aim
	if prone:
		head_yaw = head_yaw * 0.4 * (1.0 - crawl) - chest_roll
	elif not kick.is_empty() or not move.is_empty():
		# Les yeux restent sur la cible malgré la rotation du bassin.
		head_yaw = -0.8 * (hip_yaw + kick_torso_yaw)
	else:
		# La tête se tourne vers ce qu'il regarde (l'épaulement vise déjà).
		var look := _look_yaw(1.0)
		if not is_nan(look):
			head_yaw = lerpf(look, head_yaw, aim)
	head_yaw += pivot_head * (1.0 - aim)
	_head.rotation.x = lerp_angle(_head.rotation.x, head_pitch, fast)
	_head.rotation.y = lerp_angle(_head.rotation.y, head_yaw, blend)
	# La tête reste tournée vers l'avant malgré le balancement des épaules.
	_head.rotation.z = lerp_angle(_head.rotation.z, -0.8 * chest_turn, blend)

	# Arme : basse, épaulée ou en position couchée ; inclinée pendant le
	# rechargement ; à la bretelle sur le flanc pour libérer les mains.
	var rifle_target := _rifle_prone if prone else _rifle_hold.interpolate_with(_rifle_aim, aim)
	var shield := _update_shield(delta, prone)
	_hostage = move_toward(_hostage, 1.0 if hostage_hold and not is_dead else 0.0, delta / SHIELD_TIME)
	_carry = move_toward(_carry, 1.0 if carrying and not is_dead else 0.0, delta / SHIELD_TIME)
	# Bouclier levé : l'arme de poing passe à droite du bouclier.
	rifle_target.origin += SHIELD_PISTOL_OFFSET * shield
	# Pistolet qui sort de l'étui (ou y rentre).
	var draw := smoothstep(0.0, 1.0, _draw) if _sidearm_built else 1.0
	if draw < 1.0:
		rifle_target = HOLSTER.interpolate_with(rifle_target, draw)
		_rifle_base = rifle_target
	if prone:
		# Arme portée par la main droite, qui avance avec le coude droit.
		rifle_target.origin += Vector3(0.0, -0.1 * s, -0.04) * crawl
	if reloading:
		var tilt := sample_keys(RELOAD_TILT, reload_progress)
		rifle_target = rifle_target * Transform3D(Basis.from_euler(Vector3(0.25 * tilt, 0.0, -0.6 * tilt)), Vector3(-0.04 * tilt, 0.04 * tilt, 0.0))
	# Une frappe sans l'arme la met à la bretelle ; le coup de crosse la garde.
	var slung := _sling if butt else maxf(_sling, minf(strike * 1.5, 1.0))
	if grapple or grabbed or throwing or crate_grip:
		slung = 1.0
	if slung > 0.0:
		rifle_target = _sling_transform(rifle_target, slung)
	if butt:
		rifle_target = _butt_transform(rifle_target, punch_t)
	if shove and _sling < 0.5:
		rifle_target = _shove_transform(rifle_target, shove_t)
	if is_armed and guard > 0.0 and not butt and not shove:
		rifle_target = rifle_target.interpolate_with(_rifle_block, guard)
	if block:
		rifle_target = rifle_target.interpolate_with(_rifle_block, defend_w)
	_rifle_base = _rifle_base.interpolate_with(rifle_target, 1.0 - exp(-(40.0 if butt or shove or block else 14.0) * delta))
	var recoil := exp(-_shot_time / RECOIL_DECAY)
	_rifle.transform = _rifle_base * Transform3D(Basis(Vector3.RIGHT, 0.12 * recoil), Vector3(0.0, 0.0, 0.06 * recoil))
	var pump := pump_offset(_shot_time) if _pump else 0.0
	if _pump:
		_pump.position = _pump_rest + Vector3(0.0, 0.0, pump)

	# Bras : mains sur l'arme (IK), ou le long du corps sans arme.
	var target: Array
	if is_armed:
		var left := _rifle.transform * ((LEFT_GRIP_PRONE if prone else _left_grip) + Vector3(0.0, 0.0, pump))
		var right := _rifle.transform * RIGHT_GRIP
		if reloading:
			left = _reload_hand(reload_progress)
		elif prone:
			# La main gauche lâche l'arme et prend appui au sol devant
			# l'épaule ; elle se soulève en avançant.
			var planted := Vector3(-0.27, 0.88 + 0.15 * s, -0.16 + 0.07 * maxf(c, 0.0))
			left = left.lerp(planted, crawl)
		# Geste de la bretelle : la main gauche lâche le garde-main dès que
		# le canon descend, la droite lâche la poignée une fois l'arme sur
		# le flanc.
		left = left.lerp(_free_hand(-1.0, prone, s, c, moving, crawl), smoothstep(0.35, 0.75, _sling))
		right = right.lerp(_free_hand(1.0, prone, s, c, moving, crawl), smoothstep(0.65, 1.0, _sling))
		# La main gauche ne vient sur le pistolet qu'une fois sorti de l'étui.
		if draw < 1.0:
			left = left.lerp(_free_hand(-1.0, prone, s, c, moving, crawl), 1.0 - smoothstep(0.6, 1.0, draw))
		if shield > 0.0:
			left = left.lerp(_shield.transform * SHIELD_HANDLE, shield)
		if _hostage > 0.0:
			left = left.lerp(HOSTAGE_LEFT, smoothstep(0.0, 1.0, _hostage))
		if _carry > 0.0:
			left = left.lerp(CARRY_LEFT, smoothstep(0.0, 1.0, _carry))
			right = right.lerp(CARRY_RIGHT, smoothstep(0.0, 1.0, _carry))
		target = _solve_arms(left, right, PRONE_ELBOW_POLE if prone else ARM_POLE)
	else:
		target = _arm_poses[ArmPose.RIFLE]
	if uppercut:
		var free_left := _free_hand(-1.0, false, s, c, moving, 0.0)
		var free_right := _free_hand(1.0, false, s, c, moving, 0.0)
		target = _solve_arms(_sample_points(UPPERCUT_LEFT, free_left, punch_t), _sample_points(UPPERCUT_RIGHT, free_right, punch_t))
	elif not move.is_empty():
		var free_left := _free_hand(-1.0, false, s, c, moving, 0.0)
		var free_right := _free_hand(1.0, false, s, c, moving, 0.0)
		if move.has("right"):
			var times: Array[float] = move["times"]
			target = _solve_arms(_path(times, move["left"], free_left, punch_t), _path(times, move["right"], free_right, punch_t), move.get("pole", ARM_POLE))
		else:
			var fists := minf(punch_t / 0.2, 1.0) * minf((1.0 - punch_t) / 0.3, 1.0)
			target = _solve_arms(free_left.lerp(GUARD_LEFT, fists), free_right.lerp(GUARD_RIGHT, fists))
	elif grapple:
		var choke := strike_move == StrikeMove.CHOKE
		var free_left := _free_hand(-1.0, false, s, c, moving, 0.0)
		var free_right := _free_hand(1.0, false, s, c, moving, 0.0)
		var times := CHOKE_TIMES if choke else CUT_TIMES
		target = _solve_arms(_path(times, CHOKE_LEFT if choke else CUT_LEFT, free_left, punch_t), _path(times, CHOKE_RIGHT if choke else CUT_RIGHT, free_right, punch_t))
	elif grabbed:
		# Mains à la gorge, sur le bras qui l'étrangle.
		target = _solve_arms(Vector3(-0.08, 0.56, -0.15), Vector3(0.08, 0.56, -0.15))
	elif throwing:
		var free_left := _free_hand(-1.0, posture == Posture.PRONE, s, c, moving, 0.0)
		var free_right := _free_hand(1.0, posture == Posture.PRONE, s, c, moving, 0.0)
		var times: Array[float] = toss["times"]
		target = _solve_arms(_path(times, toss["left"], free_left, throw_t), _path(times, toss["right"], free_right, throw_t))
	elif grip > 0.0:
		# Mains sur la caisse : cibles fixes dans le repère du modèle,
		# ramenées dans celui du torse (qui se penche).
		var hand := CRATE_PULL_HAND if crate_pull else CRATE_PUSH_HAND
		var to_torso := (_body.transform * _hips.transform * _torso.transform).affine_inverse()
		var left := to_torso * Vector3(-hand.x, hand.y, hand.z)
		var right := to_torso * hand
		target = _solve_arms(_free_hand(-1.0, false, s, c, moving, 0.0).lerp(left, grip), _free_hand(1.0, false, s, c, moving, 0.0).lerp(right, grip))
	elif shove and (not is_armed or _sling >= 0.5):
		# Poussée des deux mains.
		var free_left := _free_hand(-1.0, false, s, c, moving, 0.0)
		var free_right := _free_hand(1.0, false, s, c, moving, 0.0)
		target = _solve_arms(_path(SHOVE_TIMES, SHOVE_LEFT, free_left, shove_t), _path(SHOVE_TIMES, SHOVE_RIGHT, free_right, shove_t))
	elif parry and not block:
		var free_left := _free_hand(-1.0, false, s, c, moving, 0.0)
		var free_right := _free_hand(1.0, false, s, c, moving, 0.0)
		target = _solve_arms(free_left.lerp(PARRY_LEFT, defend_w), free_right.lerp(PARRY_RIGHT, defend_w))
	elif stagger > 0.0 and not is_armed:
		var free_left := _free_hand(-1.0, false, s, c, moving, 0.0)
		var free_right := _free_hand(1.0, false, s, c, moving, 0.0)
		target = _solve_arms(free_left.lerp(STAGGER_LEFT, stagger), free_right.lerp(STAGGER_RIGHT, stagger))
	elif hands_up and not is_armed and strike_progress < 0.0:
		# Il se rend : mains en l'air, paumes ouvertes.
		target = _solve_arms(HANDS_UP_LEFT, HANDS_UP_RIGHT, Vector3(1.0, -0.2, 0.3))
	elif guard > 0.0 and not is_armed and strike_progress < 0.0:
		var free_left := _free_hand(-1.0, false, s, c, moving, 0.0)
		var free_right := _free_hand(1.0, false, s, c, moving, 0.0)
		var sway := Vector3(0.0, 0.015 * sin(_time * 6.0), 0.0)
		target = _solve_arms(free_left.lerp(GUARD_LEFT + Vector3(0.0, 0.0, -0.06) + sway, guard), free_right.lerp(GUARD_RIGHT + sway, guard))
	elif not kick.is_empty():
		# Poings en garde devant le visage pendant le coup de pied.
		var fists := minf(punch_t / 0.2, 1.0) * minf((1.0 - punch_t) / 0.3, 1.0)
		target = _solve_arms(_free_hand(-1.0, false, s, c, moving, 0.0).lerp(GUARD_LEFT, fists), _free_hand(1.0, false, s, c, moving, 0.0).lerp(GUARD_RIGHT, fists))
	if swim > 0.0:
		# Brasse : les mains partent devant, s'écartent, reviennent sous la
		# poitrine.
		var stroke := fposmod(_swim_phase / TAU, 1.0)
		var strokes := _solve_arms(_swim_hand(-1.0, stroke, moving), _swim_hand(1.0, stroke, moving), PRONE_ELBOW_POLE)
		target = target.duplicate()
		for i in target.size():
			target[i] = (target[i] as Quaternion).slerp(strokes[i], swim)
	if pickup > 0.0:
		var to_torso := (_body.transform * _hips.transform * _torso.transform).affine_inverse()
		var left_hand := is_armed and _sling < 0.5
		var ground := to_torso * Vector3(PICKUP_HAND.x * (-1.0 if left_hand else 1.0), PICKUP_HAND.y, PICKUP_HAND.z)
		var reach := _solve_arms(ground, ground) if not left_hand else _solve_arms(ground, _rifle.transform * RIGHT_GRIP)
		# Copie : `target` peut être une pose de référence partagée.
		target = target.duplicate()
		for i in target.size():
			if (i < 2) == left_hand:
				target[i] = (target[i] as Quaternion).slerp(reach[i], pickup)
	if work > 0.0:
		var to_torso := (_body.transform * _hips.transform * _torso.transform).affine_inverse()
		var hands := _work_hands()
		var reach := _solve_arms(to_torso * hands[0], to_torso * hands[1])
		target = target.duplicate()
		for i in target.size():
			target[i] = (target[i] as Quaternion).slerp(reach[i], work)
	# Un coup de poing est rapide : les bras suivent sans retard.
	var arm_blend := 1.0 - exp(-(60.0 if unarmed_strike or grapple or shove or defend or throwing else 25.0) * delta)
	for i in _arm_joints.size():
		var goal: Quaternion = target[i]
		if strike > 0.0 and not unarmed_strike:
			goal = goal.slerp(_arm_poses[ArmPose.STRIKE][i], strike)
		_arm_joints[i].quaternion = _arm_joints[i].quaternion.slerp(goal, arm_blend)
	var held_object := throw_object if throwing and not released else ThrowObject.NONE
	_hand_grenade.visible = held_object == ThrowObject.GRENADE
	_hand_smoke.visible = held_object == ThrowObject.SMOKE or held_object == ThrowObject.STUN
	_hand_pebble.visible = held_object == ThrowObject.PEBBLE
	_hatchet.visible = strike_progress >= 0.0 and strike_move == StrikeMove.HATCHET_CHOP and not is_dead
	_knife.visible = (strike > 0.0 and strike_with_knife) or held_object == ThrowObject.KNIFE or (grapple and strike_move == StrikeMove.THROAT_CUT and punch_t > 0.1 and punch_t < 0.9)
	_update_magazines()

	# Doigts : serrés sur l'arme, le couteau, la grenade ou en poing ; ouverts
	# pour pousser, parer, prendre appui ; détendus sinon.
	var curl := Vector2(0.35, 0.35)
	if is_armed:
		var held := 1.0 - smoothstep(0.35, 0.75, _sling)
		curl = curl.lerp(Vector2(0.95, 1.0), held)
		if prone:
			curl.x = lerpf(curl.x, 0.15, crawl)
	if not move.is_empty() and move.get("open", false):
		curl = Vector2(0.55, 0.55)
	elif uppercut or not kick.is_empty() or butt or not move.is_empty():
		curl = Vector2(1.0, 1.0)
	elif grapple:
		curl = Vector2(0.55, 1.0 if strike_move == StrikeMove.THROAT_CUT else 0.6)
	elif grabbed:
		curl = Vector2(0.7, 0.7)
	elif throwing:
		# La main gauche se referme sur la goupille, puis s'ouvre.
		var pin := 0.9 if throw_style in [ThrowStyle.OVERHAND, ThrowStyle.LOB] and throw_t > 0.12 and throw_t < 0.3 else 0.3
		curl = Vector2(pin, 0.15 if released else 1.0)
	elif hands_up and not is_armed:
		curl = Vector2(0.1, 0.1)
	elif grip > 0.0 or (shove and not is_armed) or (parry and not block):
		curl = curl.lerp(Vector2(0.12, 0.12), maxf(grip, 1.0 if shove or parry else 0.0))
	elif strike > 0.0:
		curl.y = 1.0
	elif guard > 0.0:
		curl = curl.lerp(Vector2.ONE, guard)
	if work > 0.5:
		curl = Vector2(0.5, 0.6)
	if reloading:
		curl.x = 0.85
	if pickup > 0.0:
		# Main ouverte en descendant, refermée sur l'objet en remontant.
		var grab := 0.1 if _pickup_time < PICKUP_DURATION * 0.5 else 0.9
		if is_armed and _sling < 0.5:
			curl.x = grab
		else:
			curl.y = grab
	_animate_fingers(curl, delta)

	effort = 1.0 if unarmed_strike or grapple or throwing or shove or strike > 0.0 or (grip > 0.0 and walk > 0.05) else 0.0
	pain = maxf(maxf(hit * _hit_strength, stagger), 1.0 if grabbed else 0.0)


## Mesure le déplacement réel du modèle depuis l'image précédente (le
## modèle ne connaît pas la vitesse de son unité, seulement `move_ratio`).
func _measure_motion(delta: float) -> void:
	if not is_inside_tree() or delta <= 0.0:
		return
	var framed := is_instance_valid(motion_frame)
	var position_now := motion_frame.to_local(global_position) if framed else global_position
	var moved := Vector3.ZERO if _last_position == Vector3.INF else position_now - _last_position
	_last_position = position_now
	# Téléportation (placement, escalade scriptée) : on l'ignore.
	if moved.length() > 0.5:
		moved = Vector3.ZERO
	if framed:
		moved = motion_frame.global_basis.orthonormalized() * moved
	var local := global_basis.inverse() * (moved / delta)
	_motion = _motion.lerp(Vector2(local.x, -local.z), 1.0 - exp(-12.0 * delta))
	# Lacet dans le repère où il se déplace (un véhicule qui vire ne le fait
	# pas piétiner) ; un saut d'orientation (placement) est ignoré.
	var heading := global_basis.orthonormalized()
	if framed:
		heading = motion_frame.global_basis.orthonormalized().inverse() * heading
	var yaw := heading.get_euler().y
	var turned := 0.0 if is_nan(_last_yaw) else wrapf(yaw - _last_yaw, -PI, PI)
	_last_yaw = yaw
	if absf(turned) > 1.0:
		turned = 0.0
	_turn_rate = lerpf(_turn_rate, turned / delta, 1.0 - exp(-10.0 * delta))


## Part du déplacement vers l'arrière (0 à 1).
func _backward() -> float:
	var speed := _motion.length()
	return 0.0 if speed < 0.3 else clampf(-_motion.y / speed, 0.0, 1.0)


## Part du déplacement sur le côté (0 à 1), au-delà de la marche en crabe.
func _sideways() -> float:
	var speed := _motion.length()
	return 0.0 if speed < 0.3 else smoothstep(0.55, 0.85, absf(_motion.x) / speed)


## Bruit de pas à chaque pied posé (deux par cycle), plus fort en courant,
## plus discret accroupi ; bruissement en rampant.
func _play_steps(walk: float, moving: float, prone: bool) -> void:
	var step := floori(_phase / PI)
	if step == _last_step:
		return
	_last_step = step
	if moving < 0.15 or not is_inside_tree() or silent:
		return
	if prone:
		Sfx.play_at(&"crawl", global_position, -16.0, 0.15)
		return
	var volume := -14.0
	if walk > 1.3:
		volume = -8.0
	elif posture == Posture.CROUCHED or crate_grip:
		volume = -18.0
	Sfx.play_at(&"step", global_position, volume, 0.12)


## Angle de flexion des cuisses (genoux à deux fois cet angle) qui abaisse le
## bassin de `dip` sans décoller les pieds du sol.
## Mains du travail en cours (repère du modèle) : à plat au sol devant soi
## pour une charge (la droite tapote) ; tendues vers le blessé, ou sur son
## propre avant-bras, pour un pansement que la droite enroule.
func _work_hands() -> Array[Vector3]:
	if _work_kind == HandWork.PLANT:
		return [PLANT_LEFT, PLANT_RIGHT + Vector3(0.0, WORK_SWING * 0.6 * sin(_time * WORK_TAP), 0.0)]
	var height := HEAL_HEIGHT.x if posture == Posture.STANDING else HEAL_HEIGHT.y
	var wrap := Vector2(cos(_time * WORK_WRAP), sin(_time * WORK_WRAP)) * WORK_SWING
	if self_care:
		return [Vector3(-0.18, height - 0.08, -0.3), Vector3(-0.06 + wrap.x, height - 0.02 + wrap.y, -0.36)]
	return [Vector3(-0.1, height, -0.46), Vector3(0.1 + wrap.x, height + wrap.y, -0.44)]


func _knee_bend(dip: float) -> float:
	return acos(clampf((THIGH_LENGTH + SHIN_LENGTH - dip) / (THIGH_LENGTH + SHIN_LENGTH), -1.0, 1.0))


## Position d'une main le long d'une trajectoire `points` aux instants
## `times` ; la première et la dernière clé valent `rest`.
func _path(times: Array[float], points: Array[Vector3], rest: Vector3, t: float) -> Vector3:
	var last := times.size() - 1
	for i in range(1, times.size()):
		if t <= times[i]:
			var weight := smoothstep(0.0, 1.0, (t - times[i - 1]) / (times[i] - times[i - 1]))
			var from := rest if i - 1 == 0 else points[i - 1]
			var to := rest if i == last else points[i]
			return from.lerp(to, weight)
	return rest


## Position de l'arme pendant le coup de crosse ; `base` au début et à la fin.
func _butt_transform(base: Transform3D, t: float) -> Transform3D:
	var last := BUTT_TIMES.size() - 1
	for i in range(1, BUTT_TIMES.size()):
		if t <= BUTT_TIMES[i]:
			var from_t := BUTT_TIMES[i - 1]
			var weight := smoothstep(0.0, 1.0, (t - from_t) / (BUTT_TIMES[i] - from_t))
			var from := base if i - 1 == 0 else _butt_keys[i - 2]
			var to := base if i == last else _butt_keys[i - 1]
			return from.interpolate_with(to, weight)
	return base


## Arme pendant la poussée : ramenée en travers de la poitrine, puis
## projetée en avant à deux mains, et retour.
func _shove_transform(base: Transform3D, t: float) -> Transform3D:
	if t <= SHOVE_TIMES[1]:
		return base.interpolate_with(_rifle_shove_chamber, smoothstep(0.0, 1.0, t / SHOVE_TIMES[1]))
	if t <= SHOVE_TIMES[2]:
		return _rifle_shove_chamber.interpolate_with(_rifle_shove_push, smoothstep(0.0, 1.0, (t - SHOVE_TIMES[1]) / (SHOVE_TIMES[2] - SHOVE_TIMES[1])))
	return _rifle_shove_push.interpolate_with(base, smoothstep(0.0, 1.0, (t - SHOVE_TIMES[2]) / (1.0 - SHOVE_TIMES[2])))


## Position interpolée le long d'une trajectoire de main aux instants
## `UPPERCUT_TIMES` ; la première et la dernière clé valent `rest`.
func _sample_points(points: Array[Vector3], rest: Vector3, t: float) -> Vector3:
	var last := UPPERCUT_TIMES.size() - 1
	for i in range(1, UPPERCUT_TIMES.size()):
		if t <= UPPERCUT_TIMES[i]:
			var from_t := UPPERCUT_TIMES[i - 1]
			var weight := smoothstep(0.0, 1.0, (t - from_t) / (UPPERCUT_TIMES[i] - from_t))
			var from := rest if i - 1 == 0 else points[i - 1]
			var to := rest if i == last else points[i]
			return from.lerp(to, weight)
	return rest


## Poids (0 à 1) de la réaction à l'impact en cours : montée brève, retour lent.
func _hit_weight() -> float:
	if _hit_time >= HIT_DURATION:
		return 0.0
	var t := _hit_time / HIT_DURATION
	return minf(t * 6.0, 1.0) * (1.0 - t) * (1.0 - t)


## Position de la main gauche pendant le rechargement (repère du torse).
func _reload_hand(t: float) -> Vector3:
	var rifle := _rifle.transform
	var points: Array[Vector3] = [rifle * _left_grip, rifle * MAG_WELL, rifle * MAG_DROP, MAG_POUCH, rifle * MAG_BELOW, rifle * MAG_WELL, rifle * _left_grip]
	for i in range(1, RELOAD_HAND_TIMES.size()):
		if t <= RELOAD_HAND_TIMES[i]:
			var from_t := RELOAD_HAND_TIMES[i - 1]
			var weight := smoothstep(0.0, 1.0, (t - from_t) / (RELOAD_HAND_TIMES[i] - from_t))
			return points[i - 1].lerp(points[i], weight)
	return points[points.size() - 1]


## Chargeur sur l'arme ou dans la main gauche selon l'avancement du
## rechargement ; le chargeur vide tombe au sol.
func _update_magazines() -> void:
	var t := reload_progress if is_armed and not is_dead else -1.0
	if _tube_fed:
		# Cartouche par cartouche : rien ne sort de l'arme, rien ne tombe.
		_rifle_mag.visible = true
		_hand_mag.visible = false
		return
	var out := t >= RELOAD_MAG_OUT and t < RELOAD_MAG_IN
	_rifle_mag.visible = not out
	_hand_mag.visible = out and (t < RELOAD_MAG_DROP or t >= RELOAD_MAG_TAKEN)
	if t < 0.0 or t < RELOAD_MAG_OUT:
		_mag_dropped = false
	elif t >= RELOAD_MAG_DROP and not _mag_dropped:
		_mag_dropped = true
		_drop_magazine()


func _drop_magazine() -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var mag := MeshInstance3D.new()
	mag.mesh = (_hand_mag as MeshInstance3D).mesh
	mag.material_override = _m_weapon
	get_tree().current_scene.add_child(mag)
	mag.global_transform = _hand_mag.global_transform
	var ground := Vector3(mag.global_position.x, global_position.y + 0.03, mag.global_position.z)
	var tween := mag.create_tween()
	tween.tween_property(mag, "global_position", ground, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(mag, "rotation", Vector3(PI / 2.0, randf() * TAU, 0.0), 0.25)
	tween.tween_interval(4.0)
	tween.tween_callback(mag.queue_free)


## Chute (mort ou perte de connaissance) : les genoux cèdent, le corps bascule
## sur le dos et l'arme tombe à côté. Couché, il s'affaisse simplement.
func _animate_death(delta: float) -> void:
	_death_time += delta
	var t := _death_time
	var blend := 1.0 - exp(-14.0 * delta)
	var hips_y := HIP_HEIGHT
	var thigh := Vector2.ZERO
	var knee := Vector2.ZERO
	var spread := Vector2(-0.1, 0.1)
	var lean := 0.0
	var pitch := 0.0
	var roll := 0.0
	var pos := Vector3.ZERO
	var head := Vector3.ZERO
	var limp: Array = _arm_poses[ArmPose.LIMP]
	var dropped := _rifle_dropped
	if _death_forward and t >= 1.1:
		# Fin de la chute vers l'avant : même pose qu'une mort à plat ventre.
		_death_prone = true
		_death_forward = false
	if _death_forward:
		hips_y = sample_keys(DEATH_FWD_HIPS, t)
		thigh = Vector2.ONE * sample_keys(DEATH_FWD_THIGH, t)
		knee = Vector2.ONE * sample_keys(DEATH_FWD_KNEE, t)
		lean = sample_keys(DEATH_FWD_LEAN, t)
		pitch = sample_keys(DEATH_FWD_PITCH, t)
		pos = Vector3(0.0, sample_keys(DEATH_FWD_POS_Y, t), sample_keys(DEATH_FWD_POS_Z, t))
		head = Vector3(0.3 * smoothstep(0.5, 1.1, t), signf(_death_twist + 0.001) * 1.1 * smoothstep(0.6, 1.1, t), 0.0)
		limp = _arm_poses[ArmPose.LIMP_PRONE]
		dropped = _rifle_dropped_prone
	elif _death_prone:
		pitch = -PI / 2.0
		pos = PRONE_BODY_POS - Vector3(0.0, 0.03, 0.0)
		thigh = Vector2(0.1, 0.1)
		knee = Vector2(-0.2, -0.2)
		spread = Vector2(-0.15, 0.15)
		head = Vector3(0.3, signf(_death_twist + 0.001) * 1.1, 0.0)
		limp = _arm_poses[ArmPose.LIMP_PRONE]
		dropped = _rifle_dropped_prone
	else:
		hips_y = sample_keys(DEATH_HIPS, t)
		thigh = Vector2(sample_keys(DEATH_THIGH_L, t), sample_keys(DEATH_THIGH_R, t))
		knee = Vector2(sample_keys(DEATH_KNEE_L, t), sample_keys(DEATH_KNEE_R, t))
		lean = sample_keys(DEATH_LEAN, t)
		pitch = sample_keys(DEATH_PITCH, t)
		roll = _death_twist * smoothstep(0.3, 1.0, t)
		pos = Vector3(0.0, sample_keys(DEATH_POS_Y, t), sample_keys(DEATH_POS_Z, t))
		head = Vector3(sample_keys(DEATH_HEAD, t), _death_twist * 1.5 * smoothstep(0.6, 1.1, t), 0.0)
	_body.rotation.x = lerp_angle(_body.rotation.x, pitch, blend)
	_body.rotation.z = lerp_angle(_body.rotation.z, roll, blend)
	_body.position = _body.position.lerp(pos, blend)
	_hips.position.y = lerpf(_hips.position.y, hips_y, blend)
	_hips.rotation.y = lerp_angle(_hips.rotation.y, 0.0, blend)
	_leg_l.rotation.x = lerp_angle(_leg_l.rotation.x, thigh.x, blend)
	_leg_r.rotation.x = lerp_angle(_leg_r.rotation.x, thigh.y, blend)
	_leg_l.rotation.z = lerp_angle(_leg_l.rotation.z, spread.x, blend)
	_leg_r.rotation.z = lerp_angle(_leg_r.rotation.z, spread.y, blend)
	_leg_l.rotation.y = lerp_angle(_leg_l.rotation.y, 0.0, blend)
	_leg_r.rotation.y = lerp_angle(_leg_r.rotation.y, 0.0, blend)
	_knee_l.rotation.x = lerp_angle(_knee_l.rotation.x, knee.x, blend)
	_knee_r.rotation.x = lerp_angle(_knee_r.rotation.x, knee.y, blend)
	if _death_prone:
		_ankle_l.rotation.x = lerpf(_ankle_l.rotation.x, ANKLE_MIN, blend)
		_ankle_r.rotation.x = lerpf(_ankle_r.rotation.x, ANKLE_MIN, blend)
	else:
		_level_feet()
	_lean = lerpf(_lean, lean, blend)
	_torso_yaw = lerp_angle(_torso_yaw, 0.0, blend)
	_torso.rotation = Vector3(_lean, _torso_yaw, 0.0)
	_head.rotation = _head.rotation.lerp(head, blend)
	# Les bras suivent la chute avec retard, puis retombent au sol.
	var slow := 1.0 - exp(-(1.5 if t < 0.6 else 6.0) * delta)
	for i in _arm_joints.size():
		_arm_joints[i].quaternion = _arm_joints[i].quaternion.slerp(limp[i], slow)
	_rifle_base = _rifle_base.interpolate_with(dropped, slow)
	_rifle.transform = _rifle_base
	_knife.visible = false
	_hand_grenade.visible = false
	_hand_smoke.visible = false
	_hatchet.visible = false
	_hand_pebble.visible = false
	_update_magazines()
	_animate_fingers(Vector2(0.3, 0.3), delta)
	# Grimace pendant la chute, puis visage détendu.
	effort = 0.0
	pain = 1.0 - smoothstep(0.6, 1.4, t)


## Retire ou rend la carabine. Sans arme, la pose de repos des bras devient
## « bras le long du corps ».
## Copie de l'arme en main, posée dans le monde (`parent`) à l'endroit où elle
## est : l'arme arrachée ou lâchée. Renvoie null sans arme.
func weapon_copy(parent: Node) -> Node3D:
	if not is_armed or _rifle == null:
		return null
	var copy := _rifle.duplicate() as Node3D
	copy.name = "DroppedWeapon"
	for child in copy.find_children("MuzzleFlash", "", true, false):
		child.queue_free()
	parent.add_child(copy)
	copy.global_transform = _rifle.global_transform
	return copy


func set_armed(value: bool) -> void:
	is_armed = value
	_rifle.visible = value
	if value:
		_arm_poses[ArmPose.RIFLE] = _solve_arms(_rifle_hold * Vector3(0.0, -0.02, -0.33), _rifle_hold * Vector3(0.0, -0.05, 0.05))
	else:
		_arm_poses[ArmPose.RIFLE] = _solve_arms(Vector3(-0.29, 0.0, -0.03), Vector3(0.29, 0.0, -0.03))
	for i in _arm_joints.size():
		_arm_joints[i].quaternion = _arm_poses[ArmPose.RIFLE][i]


## Sacoche de documents d'un officier, sur la hanche gauche (cuir brun,
## rabat, bandoulière).
func set_documents(carried: bool) -> void:
	var existing := _torso.get_node_or_null("Documents")
	if existing:
		existing.visible = carried
		return
	if not carried:
		return
	var case := _pivot(_torso, Vector3.ZERO, "Documents")
	var leather := _mat(Color(0.32, 0.18, 0.08), 0.6)
	_box(case, Vector3(0.06, 0.2, 0.26), Vector3(-0.2, -0.02, 0.0), leather)
	_box(case, Vector3(0.065, 0.08, 0.26), Vector3(-0.2, 0.06, 0.0), _mat(Color(0.22, 0.12, 0.05), 0.6))
	_box(case, Vector3(0.02, 0.5, 0.03), Vector3(-0.05, 0.25, -0.02), leather).rotation.z = -0.55


## Lance-roquettes porté en travers du dos (ennemi antiaérien) : tube vert,
## poignée, roquette en tête.
func set_launcher(carried: bool) -> void:
	var existing := _torso.get_node_or_null("Launcher")
	if existing:
		existing.visible = carried
		return
	if not carried:
		return
	var tube := _pivot(_torso, Vector3(0.0, 0.32, 0.2), "Launcher")
	tube.rotation = Vector3(0.0, 0.0, 0.75)
	var olive := _mat(Color(0.3, 0.33, 0.22), 0.8)
	_cylinder(tube, 0.045, 0.95, Vector3.ZERO, olive)
	_cylinder(tube, 0.05, 0.06, Vector3(0.0, -0.46, 0.0), _m_weapon)
	_box(tube, Vector3(0.03, 0.1, 0.04), Vector3(0.0, -0.08, -0.06), _m_weapon)
	var head := MeshInstance3D.new()
	head.mesh = LowPoly.frustum(0.0, 0.075, 0.2, 8)
	head.material_override = olive
	head.position = Vector3(0.0, 0.57, 0.0)
	tube.add_child(head)


## Piste `name` du mouvement `move` à l'instant `t` (0 si elle manque).
## Instant (0 à 1) où l'objet quitte la main, pour le geste `style`.
static func throw_release(style: ThrowStyle) -> float:
	return THROWS[style]["release"]


## Durée du geste `style`, rapportée à `UnitStats.throw_time`.
static func throw_duration(style: ThrowStyle) -> float:
	return THROWS[style]["duration"]


static func _track(move: Dictionary, name: String, t: float) -> float:
	return sample_keys(move[name], t) if move.has(name) else 0.0


## Valeur interpolée (avec adoucissement) d'une piste d'images clés donnée
## par paires (instant, valeur).
static func sample_keys(keys: Array, t: float) -> float:
	var count := keys.size() / 2
	if t <= keys[0]:
		return keys[1]
	for i in range(1, count):
		if t <= keys[i * 2]:
			var from_t: float = keys[(i - 1) * 2]
			var weight := smoothstep(0.0, 1.0, (t - from_t) / (keys[i * 2] - from_t))
			return lerpf(keys[(i - 1) * 2 + 1], keys[i * 2 + 1], weight)
	return keys[count * 2 - 1]


## Pose d'escalade à l'instant `climb_progress` (le déplacement du corps dans
## le monde est géré par l'unité).
func _animate_climb(delta: float) -> void:
	_transition_duration = 0.0
	_hips.rotation.y = 0.0
	var t := clampf(climb_progress, 0.0, 1.0)
	var down := climb_descending
	if down and climb_jump:
		_animate_jump(delta, t)
		return
	var blend := 1.0 - exp(-25.0 * delta)
	_body.rotation.x = lerp_angle(_body.rotation.x, 0.0, blend)
	_body.rotation.z = lerp_angle(_body.rotation.z, 0.0, blend)
	_body.position = _body.position.lerp(Vector3.ZERO, blend)
	_leg_l.rotation.z = 0.0
	_leg_r.rotation.z = 0.0
	_leg_l.rotation.y = 0.0
	_leg_r.rotation.y = 0.0
	_hips.position.y = sample_keys(CLIMB_DOWN_HIPS if down else CLIMB_UP_HIPS, t)
	_leg_l.rotation.x = sample_keys(CLIMB_DOWN_THIGH if down else CLIMB_UP_THIGH_L, t)
	_knee_l.rotation.x = sample_keys(CLIMB_DOWN_KNEE if down else CLIMB_UP_KNEE_L, t)
	_leg_r.rotation.x = sample_keys(CLIMB_DOWN_THIGH if down else CLIMB_UP_THIGH_R, t)
	_knee_r.rotation.x = sample_keys(CLIMB_DOWN_KNEE if down else CLIMB_UP_KNEE_R, t)
	_level_feet()
	_torso.rotation.x = sample_keys(CLIMB_DOWN_LEAN if down else CLIMB_UP_LEAN, t)
	_torso.rotation.y = 0.0
	_torso.rotation.z = 0.0
	_lean = _torso.rotation.x
	_torso_yaw = 0.0
	_head.rotation = Vector3(-0.5 * _torso.rotation.x, 0.0, 0.0)
	_sling = move_toward(_sling, _sling_goal(), delta / SLING_TIME)
	var sling := maxf(_sling, sample_keys(CLIMB_DOWN_SLING if down else CLIMB_UP_SLING, t))
	_rifle.transform = _sling_transform(_rifle_hold, sling)
	_rifle_base = _rifle.transform
	_apply_arm_keys(CLIMB_DOWN_ARMS if down else CLIMB_UP_ARMS, t)
	effort = 0.0 if down else 1.0
	pain = 0.0
	_animate_fingers(_climb_curl(CLIMB_DOWN_ARMS if down else CLIMB_UP_ARMS, t), delta)


## Pose du saut depuis un mur à l'instant `t` (même squelette que l'escalade).
func _animate_jump(delta: float, t: float) -> void:
	_hips.position.y = sample_keys(JUMP_HIPS, t)
	var thigh := sample_keys(JUMP_THIGH, t)
	var knee := sample_keys(JUMP_KNEE, t)
	# Jambes légèrement décalées : on pose un pied après l'autre.
	_leg_l.rotation.x = thigh
	_knee_l.rotation.x = knee
	_leg_r.rotation.x = thigh * 0.9
	_knee_r.rotation.x = knee * 0.95
	_level_feet()
	_torso.rotation.x = sample_keys(JUMP_LEAN, t)
	_torso.rotation.y = 0.0
	_torso.rotation.z = 0.0
	_lean = _torso.rotation.x
	_torso_yaw = 0.0
	_head.rotation = Vector3(-0.6 * _torso.rotation.x, 0.0, 0.0)
	_sling = move_toward(_sling, _sling_goal(), delta / SLING_TIME)
	var sling := maxf(_sling, sample_keys(JUMP_SLING, t))
	_rifle.transform = _sling_transform(_rifle_hold, sling)
	_rifle_base = _rifle.transform
	_apply_arm_keys(JUMP_ARMS, t)
	_animate_fingers(_climb_curl(JUMP_ARMS, t), delta)


## Pose sur une échelle, face aux barreaux : mains sur les montants, qui
## montent l'une après l'autre ; chaque genou se lève avec la main opposée.
func _animate_ladder(delta: float) -> void:
	_transition_duration = 0.0
	var cycle := sin(fposmod(ladder_phase, 1.0) * TAU)
	var blend := 1.0 - exp(-25.0 * delta)
	_body.rotation.x = lerp_angle(_body.rotation.x, 0.0, blend)
	_body.rotation.z = lerp_angle(_body.rotation.z, 0.0, blend)
	_body.position = _body.position.lerp(Vector3.ZERO, blend)
	_hips.rotation.y = 0.0
	_hips.position.y = HIP_HEIGHT - 0.03
	_leg_l.rotation = Vector3(0.55 + 0.45 * cycle, 0.0, 0.0)
	_knee_l.rotation.x = -(0.85 + 0.75 * cycle)
	_leg_r.rotation = Vector3(0.55 - 0.45 * cycle, 0.0, 0.0)
	_knee_r.rotation.x = -(0.85 - 0.75 * cycle)
	_level_feet()
	_torso.rotation = Vector3(-0.1, 0.0, 0.0)
	_lean = _torso.rotation.x
	_torso_yaw = 0.0
	_head.rotation = Vector3(0.25, 0.0, 0.0)
	_sling = move_toward(_sling, 1.0 if is_armed else 0.0, delta / SLING_TIME)
	_rifle.transform = _sling_transform(_rifle_hold, _sling)
	_rifle_base = _rifle.transform
	var pose := _solve_arms(Vector3(-0.2, 0.52 - 0.16 * cycle, -0.3), Vector3(0.2, 0.52 + 0.16 * cycle, -0.3))
	for i in _arm_joints.size():
		_arm_joints[i].quaternion = pose[i]
	effort = 0.6
	pain = 0.0
	_animate_fingers(Vector2(0.9, 0.95), delta)


## Corde verticale, tenue devant la poitrine (repère du torse : la corde est
## en z = -`ROPE_GAP`) :
## - glissade (`FAST_ROPE`) : main droite haute, main gauche à hauteur du
##   menton, jambes croisées autour de la corde (pied droit devant, qui
##   freine), regard vers le sol ; le corps vibre un peu en glissant ;
## - montée main après main (`CLIMB`) : chaque main serre la corde et
##   descend jusqu'au ventre pendant que le corps monte, puis lâche et va
##   reprendre plus haut, en alternance ; les genoux remontent à tour de
##   rôle pour pousser sur la corde, regard vers l'appareil.
func _animate_rope(delta: float) -> void:
	_transition_duration = 0.0
	var blend := 1.0 - exp(-12.0 * delta)
	var climb := rope_move == RopeMove.CLIMB
	var high := ROPE_HAND_HEIGHT - HIP_HEIGHT
	if climb:
		var y := global_position.y
		if not is_nan(_rope_last_y):
			_rope_climb += maxf(y - _rope_last_y, 0.0) * ROPE_GRIP_SHARE / (high - ROPE_PULL_LOW)
		_rope_last_y = y
	var sway := sin(_time * 2.6)
	var push := sin(_rope_climb * TAU)
	_body.rotation.x = lerp_angle(_body.rotation.x, 0.0, blend)
	_body.rotation.z = lerp_angle(_body.rotation.z, sway * 0.025 + (0.04 * push if climb else 0.0), blend)
	_body.position = _body.position.lerp(Vector3.ZERO, blend)
	_hips.rotation.y = 0.0
	_hips.position.y = HIP_HEIGHT
	var legs: Array[Vector3]
	var knees: Vector2
	if climb:
		# Cuisses serrées autour de la corde ; chaque genou remonte quand la
		# main du même côté tire.
		legs = [Vector3(0.45 + 0.3 * push, 0.0, 0.12), Vector3(0.45 - 0.3 * push, 0.0, -0.12)]
		knees = Vector2(-0.7 - 0.45 * push, -0.7 + 0.45 * push)
	else:
		# Corde prise entre les jambes : pied droit devant, pied gauche derrière
		# la corde, cuisses resserrées.
		legs = [Vector3(0.32, 0.0, 0.12), Vector3(0.55, 0.0, -0.12)]
		knees = Vector2(-0.55, -0.75)
	var leg_blend := 1.0 if climb else blend
	_leg_l.rotation = _leg_l.rotation.lerp(legs[0], leg_blend)
	_leg_r.rotation = _leg_r.rotation.lerp(legs[1], leg_blend)
	_knee_l.rotation.x = lerpf(_knee_l.rotation.x, knees.x, leg_blend)
	_knee_r.rotation.x = lerpf(_knee_r.rotation.x, knees.y, leg_blend)
	# Pointes de pied tendues vers le bas, sans chercher le sol.
	_ankle_l.rotation.x = lerpf(_ankle_l.rotation.x, ANKLE_MIN * 0.6, blend)
	_ankle_r.rotation.x = lerpf(_ankle_r.rotation.x, ANKLE_MIN * 0.6, blend)
	_torso.rotation = Vector3(0.0, 0.0, 0.0)
	_lean = 0.0
	_torso_yaw = 0.0
	_head.rotation = _head.rotation.lerp(Vector3(0.35 if climb else -0.45, 0.0, 0.0), blend)
	_sling = move_toward(_sling, 1.0 if is_armed else 0.0, delta / SLING_TIME)
	_rifle.transform = _sling_transform(_rifle_hold, _sling)
	_rifle_base = _rifle.transform
	var left := Vector3(-0.03, high - 0.3, -ROPE_GAP)
	var right := Vector3(0.03, high, -ROPE_GAP)
	var curl := Vector2(0.95, 0.95)
	if climb:
		var left_hand := _rope_hand(_rope_climb)
		var right_hand := _rope_hand(_rope_climb + 0.5)
		left = Vector3(-0.04, left_hand.x, -ROPE_GAP - left_hand.y)
		right = Vector3(0.04, right_hand.x, -ROPE_GAP - right_hand.y)
		curl = Vector2(left_hand.z, right_hand.z)
	var pose := _solve_arms(left, right)
	for i in _arm_joints.size():
		_arm_joints[i].quaternion = pose[i]
	effort = 0.9 if climb else 0.5
	pain = 0.0
	_animate_fingers(curl, delta)


## Main sur la corde à l'instant `phase` du cycle de montée : (hauteur dans
## le repère du torse, écart en avant de la corde, fermeture des doigts).
## Serrée, elle descend du haut vers le ventre ; libre, elle remonte en
## s'écartant un peu de la corde pour passer devant l'autre main.
func _rope_hand(phase: float) -> Vector3:
	var high := ROPE_HAND_HEIGHT - HIP_HEIGHT
	var u := fposmod(phase, 1.0)
	if u < ROPE_GRIP_SHARE:
		return Vector3(lerpf(high, ROPE_PULL_LOW, u / ROPE_GRIP_SHARE), 0.0, 0.95)
	var r := (u - ROPE_GRIP_SHARE) / (1.0 - ROPE_GRIP_SHARE)
	return Vector3(lerpf(ROPE_PULL_LOW, high, smoothstep(0.0, 1.0, r)), 0.09 * sin(r * PI), 0.25 if r < 0.85 else 0.9)


## Doigts pendant l'escalade : ouverts pour attraper et prendre appui,
## serrés sur l'arme sinon.
func _climb_curl(keys: Array[float], t: float) -> Vector2:
	var count := keys.size() / 2
	var index := 0
	while index < count - 1 and t > keys[(index + 1) * 2]:
		index += 1
	var pose := int(keys[index * 2 + 1])
	if pose == ArmPose.REACH or pose == ArmPose.PUSH:
		return Vector2(0.1, 0.1)
	return Vector2(0.95, 1.0) if is_armed and _sling < 0.5 else Vector2(0.35, 0.35)


## IK des pieds : la cheville compense la flexion de la hanche et du genou
## pour garder la semelle parallèle au bassin (donc au sol quand le corps est
## droit), dans la limite du débattement de la cheville.
func _level_feet() -> void:
	_ankle_l.rotation.x = clampf(-(_leg_l.rotation.x + _knee_l.rotation.x), ANKLE_MIN, ANKLE_MAX)
	_ankle_r.rotation.x = clampf(-(_leg_r.rotation.x + _knee_r.rotation.x), ANKLE_MIN, ANKLE_MAX)


## Un genou à terre : le pied arrière se dresse sur la pointe, orteils
## repliés sous lui, semelle tournée vers l'arrière (`KNEEL_REAR_FOOT`).
func _tuck_rear_foot() -> void:
	if _kneel <= 0.0 or posture != Posture.CROUCHED:
		return
	var tucked := KNEEL_REAR_FOOT - (_leg_r.rotation.x + _knee_r.rotation.x)
	_ankle_r.rotation.x = lerpf(_ankle_r.rotation.x, tucked, smoothstep(0.0, 1.0, _kneel))


## Interpole les bras entre les poses d'une piste (instant, `ArmPose`).
func _apply_arm_keys(keys: Array[float], t: float) -> void:
	var count := keys.size() / 2
	var from_index := 0
	while from_index < count - 2 and t > keys[(from_index + 1) * 2]:
		from_index += 1
	var from_t := keys[from_index * 2]
	var to_t := keys[(from_index + 1) * 2]
	var weight := smoothstep(0.0, 1.0, clampf((t - from_t) / (to_t - from_t), 0.0, 1.0))
	# Arme à la bretelle : les mains ne reviennent pas sur l'arme.
	var rest := ArmPose.FREE if _sling >= 0.5 else ArmPose.RIFLE
	var from_key := int(keys[from_index * 2 + 1])
	var to_key := int(keys[(from_index + 1) * 2 + 1])
	var from_pose: Array = _arm_poses[rest if from_key == ArmPose.RIFLE else from_key]
	var to_pose: Array = _arm_poses[rest if to_key == ArmPose.RIFLE else to_key]
	for i in _arm_joints.size():
		var from_rotation: Quaternion = from_pose[i]
		_arm_joints[i].quaternion = from_rotation.slerp(to_pose[i], weight)


# --- Construction -----------------------------------------------------------

func _build_legs() -> void:
	for side: float in [-1.0, 1.0]:
		var leg := _pivot(_hips, Vector3(0.11 * side, 0.0, 0.0), "LegL" if side < 0.0 else "LegR")
		# Cuisse sculptée (`BodyMesh`) : haut arrondi, quadriceps, effilée
		# vers le genou ; plus pleine et évasée vers la hanche chez une femme.
		if not _civil:
			# Poche cargo et son rabat.
			_box(leg, Vector3(0.035, 0.13, 0.115), Vector3(0.078 * side, -0.25, 0.0), _m_pants)
			_box(leg, Vector3(0.042, 0.03, 0.122), Vector3(0.08 * side, -0.175, 0.0), _m_pants)
		var knee := _pivot(leg, Vector3(0.0, -THIGH_LENGTH, 0.0), "Knee")
		# Cuisse, genou et mollet d'un seul tenant, déformés par le squelette
		# (le bas du pantalon bouffe sur la botte).
		_skinned_limb(&"leg", leg, knee, side, THIGH_LENGTH, (1.04 if _female else 1.0) * _limb_bulk(), (0.96 if _female else 1.0) * _limb_bulk(), 0.014 if _female else 0.0, _m_pants)
		if _wears(&"knee_pads"):
			_build_knee_pad(knee)
		var ankle := _pivot(knee, Vector3(0.0, -SHIN_LENGTH, 0.0), "Ankle")
		_build_boot(knee, ankle)
		# Plis : derrière le genou (des deux côtés de la pliure) et à l'aine.
		_add_folds(FoldKind.KNEE, knee, [
			[leg, Vector3(0.0, -THIGH_LENGTH + 0.045, 0.04), 0.05, 0.0],
			[leg, Vector3(0.0, -THIGH_LENGTH + 0.07, 0.042), 0.052, 0.0],
			[knee, Vector3(0.0, -0.035, 0.041), 0.05, 0.0],
			[knee, Vector3(0.0, -0.06, 0.044), 0.05, 0.0],
		], _m_pants)
		_add_folds(FoldKind.HIP, leg, [
			[leg, Vector3(0.008 * side, -0.035, -0.072), 0.06, 0.35 * side],
			[leg, Vector3(0.012 * side, -0.07, -0.07), 0.058, 0.3 * side],
		], _m_pants)
		if side < 0.0:
			_leg_l = leg
			_knee_l = knee
			_ankle_l = ankle
		else:
			_leg_r = leg
			_knee_r = knee
			_ankle_r = ankle
			_build_sidearm(leg)


## Genouillère low poly : coussin de toile qui épouse le genou, bords
## chanfreinés ; coque rigide à facettes, arête au milieu ; sangle sous le
## genou, derrière le mollet.
func _build_knee_pad(knee: Node3D) -> void:
	var pad := _mesh(knee, _knee_pad_mesh(false), Vector3.ZERO, _m_gear)
	pad.name = "KneePad"
	_mesh(pad, _knee_pad_mesh(true), Vector3.ZERO, _m_coyote).name = "KneeCap"
	var strap := _mat(_gear_tone().darkened(0.35), 0.9)
	_mesh(knee, LowPoly.frustum(0.061, 0.059, 0.016, 8), Vector3(0.0, -0.092, 0.0), strap)


## Section de la jambe sous la genouillère (ellipse autour de l'axe du genou).
const KNEE_RADII := Vector2(0.056, 0.058)
## Coussin : angles autour du genou (degrés, 0 devant), hauteurs, épaisseur.
const KNEE_PAD_ANGLES: Array[float] = [-72.0, -60.0, -38.0, -13.0, 13.0, 38.0, 60.0, 72.0]
const KNEE_PAD_HEIGHTS: Array[float] = [-0.1, -0.088, -0.058, -0.02, 0.018, 0.046, 0.058]
## Épaisseur du coussin au bord et en plus au milieu (bombé).
const KNEE_PAD_THICKNESS := 0.011
const KNEE_PAD_BULGE := 0.011
## Coque rigide, posée sur le coussin.
const KNEE_CAP_ANGLES: Array[float] = [-42.0, -35.0, -17.0, 0.0, 17.0, 35.0, 42.0]
const KNEE_CAP_HEIGHTS: Array[float] = [-0.076, -0.067, -0.042, -0.02, 0.003, 0.026, 0.035]
const KNEE_CAP_THICKNESS := 0.01


static var _knee_pad_cache: Dictionary = {}


## Épaisseur du coussin à l'angle `angle` (degrés) et à la hauteur `y` :
## bombé au milieu du genou.
static func _knee_pad_grow(angle: float, y: float) -> float:
	var across := cos(deg_to_rad(angle))
	var along := clampf(1.0 - absf(y + 0.02) / 0.08, 0.0, 1.0)
	return KNEE_PAD_THICKNESS + KNEE_PAD_BULGE * across * along


## Coussin (`cap` faux) ou coque (`cap` vrai) de la genouillère : nappe
## autour du genou, rangées et colonnes du bord rentrées dans l'appui
## (jambe ou coussin), les autres à l'épaisseur : facettes et chanfreins.
static func _knee_pad_mesh(cap: bool) -> ArrayMesh:
	var key := "knee_pad/%s" % cap
	if _knee_pad_cache.has(key):
		return _knee_pad_cache[key]
	var angles: Array[float] = KNEE_CAP_ANGLES if cap else KNEE_PAD_ANGLES
	var heights: Array[float] = KNEE_CAP_HEIGHTS if cap else KNEE_PAD_HEIGHTS
	var last_i := angles.size() - 1
	var last_j := heights.size() - 1
	var points: Array = []
	var backs: Array = []
	for i in angles.size():
		var column: Array[Vector3] = []
		var back: Array[Vector3] = []
		var a := deg_to_rad(angles[i])
		for j in heights.size():
			var y := heights[j]
			var edge := i == 0 or i == last_i or j == 0 or j == last_j
			if (i == 0 or i == last_i) and (j == 0 or j == last_j):
				# Coins abattus : contour arrondi.
				y = lerpf(y, heights[1 if j == 0 else last_j - 1], 0.6)
			var grow := _knee_pad_grow(angles[i], y) if cap else -0.002
			if not edge:
				grow = _knee_pad_grow(angles[i], y)
				if cap:
					grow += KNEE_CAP_THICKNESS
					if angles[i] == 0.0 or heights[j] == -0.02:
						grow += 0.005  # arête de la coque
			# La jambe s'affine sous le genou (haut du tibia).
			var radii := KNEE_RADII * (1.0 - 0.18 * clampf((-0.03 - y) / 0.07, 0.0, 1.0))
			column.append(Vector3(sin(a) * (radii.x + grow), y, -0.004 - cos(a) * (radii.y + grow)))
			back.append(Vector3(sin(a) * (radii.x - 0.002), y, -0.004 - cos(a) * (radii.y - 0.002)))
		points.append(column)
		backs.append(back)
	var tool := LowPoly._begin()
	for i in angles.size() - 1:
		for j in heights.size() - 1:
			var c00: Vector3 = points[i][j]
			var c10: Vector3 = points[i + 1][j]
			var c11: Vector3 = points[i + 1][j + 1]
			var c01: Vector3 = points[i][j + 1]
			var axis := Vector3(0.0, (c00.y + c11.y) * 0.5, -0.004)
			LowPoly._quad(tool, c00, c10, c11, c01, axis)
			if not cap:
				# Dos du coussin, contre la jambe : il reste plein quand le
				# genou plié l'écarte de la jambe.
				var b00: Vector3 = backs[i][j]
				var b11: Vector3 = backs[i + 1][j + 1]
				var middle := (b00 + b11) * 0.5
				LowPoly._quad(tool, b00, backs[i + 1][j], b11, backs[i][j + 1], middle * 2.0 - axis)
	var mesh := LowPoly._commit(tool)
	_knee_pad_cache[key] = mesh
	return mesh


## Pied de la ranger, du talon (+Z) à la pointe (-Z) : [z, demi-largeur,
## hauteur du dessus] ; le dessous repose sur la semelle.
const BOOT_SECTIONS: Array[Vector3] = [
	Vector3(0.088, 0.036, 0.02), Vector3(0.07, 0.048, 0.045), Vector3(0.035, 0.055, 0.055),
	Vector3(-0.01, 0.056, 0.045), Vector3(-0.05, 0.056, 0.02), Vector3(-0.09, 0.055, -0.005),
	Vector3(-0.13, 0.052, -0.022), Vector3(-0.162, 0.044, -0.032), Vector3(-0.184, 0.026, -0.038),
]

static var _boot_cache: Dictionary = {}


## Hauteur du dessus du pied de la ranger à `z` (entre deux sections).
static func _boot_top(z: float) -> float:
	for k in BOOT_SECTIONS.size() - 1:
		var a := BOOT_SECTIONS[k]
		var b := BOOT_SECTIONS[k + 1]
		if z <= a.x and z >= b.x:
			return lerpf(a.z, b.z, (a.x - z) / (a.x - b.x))
	return BOOT_SECTIONS[BOOT_SECTIONS.size() - 1].z


## Pièce `part` de la ranger, semelle de `sole` m : `upper` (tige basse
## octogonale, à facettes), `sole` (semelle chanfreinée qui suit le
## contour, un peu plus large) ou `toe` (pare-pierres sur le bout).
static func _boot_mesh(part: StringName, sole: float) -> ArrayMesh:
	var key := "%s/%s" % [part, sole]
	if _boot_cache.has(key):
		return _boot_cache[key]
	var floor_y := BOOT_SOLE + sole
	var rings: Array[PackedVector3Array] = []
	var closed := false
	for k in BOOT_SECTIONS.size():
		var section := BOOT_SECTIONS[k]
		var z := section.x
		var hw := section.y
		var ring := PackedVector3Array()
		match part:
			&"upper":
				var b := floor_y - 0.002
				var h := section.z - b
				for p: Vector2 in [Vector2(hw * 0.92, b), Vector2(hw, b + 0.3 * h), Vector2(hw * 0.8, b + 0.75 * h), Vector2(hw * 0.35, section.z)]:
					ring.append(Vector3(p.x, p.y, z))
				closed = true
			&"sole":
				# Bout et talon un peu plus longs que le pied.
				z += 0.006 if k == 0 else (-0.006 if k == BOOT_SECTIONS.size() - 1 else 0.0)
				var w := hw + 0.005
				for p: Vector2 in [Vector2(w - 0.006, BOOT_SOLE), Vector2(w, BOOT_SOLE + 0.006), Vector2(w, floor_y)]:
					ring.append(Vector3(p.x, p.y, z))
				closed = true
			&"toe":
				if z > -0.085:
					continue
				var h := section.z - floor_y
				var w := hw + 0.003
				for p: Vector2 in [Vector2(w * 0.92, floor_y - 0.001), Vector2(w, floor_y + minf(0.3 * h, 0.02)), Vector2(hw * 0.86 + 0.003, floor_y + 0.03)]:
					ring.append(Vector3(p.x, p.y, z))
				ring.append(Vector3(0.0, floor_y + 0.03, z))
		# Moitié gauche en miroir (profil parcouru d'un bord à l'autre).
		var full := PackedVector3Array()
		for i in ring.size():
			full.append(ring[i])
		for i in range(ring.size() - 1, -1, -1):
			if ring[i].x > 0.0001:
				full.append(Vector3(-ring[i].x, ring[i].y, ring[i].z))
		rings.append(full)
	var tool := LowPoly._begin()
	var count := rings[0].size()
	var segments := count if closed else count - 1
	for r in rings.size() - 1:
		for i in segments:
			var j := (i + 1) % count
			var axis := Vector3(0.0, BOOT_SOLE + sole * 0.5 if part == &"sole" else floor_y + 0.01, (rings[r][i].z + rings[r + 1][i].z) * 0.5)
			LowPoly._quad(tool, rings[r][i], rings[r][j], rings[r + 1][j], rings[r + 1][i], axis)
	# Bouts : éventails fermés (talon, pointe).
	for r: int in ([0, rings.size() - 1] if part != &"toe" else [rings.size() - 1]):
		var ring := rings[r]
		var center := Vector3.ZERO
		for p in ring:
			center += p
		center /= ring.size()
		var facing := Vector3(0.0, 0.0, 1.0 if r == 0 else -1.0)
		for i in segments:
			LowPoly._tri(tool, center, ring[i], ring[(i + 1) % count], facing)
	var mesh := LowPoly._commit(tool)
	_boot_cache[key] = mesh
	return mesh


## Ranger (chaussure basse pour un civil). La tige est portée par la jambe
## (`knee`) : elle suit le tibia quelle que soit la flexion de la cheville ;
## le pied (`ankle`, pointe vers -Z, semelle à y = -0.08) : talon arrondi,
## cou-de-pied incliné, bout renforcé, semelle crantée au bout arrondi.
func _build_boot(knee: Node3D, ankle: Node3D) -> void:
	var top := -SHIN_LENGTH + BOOT_SHAFT
	if _civil:
		# Bas de pantalon droit sur une chaussure de ville.
		_tapered(knee, 0.052, 0.06, 0.07, Vector3(0.0, -SHIN_LENGTH + 0.07, 0.0), _muddy(_m_pants))
	else:
		# Tige : du coup-de-pied au haut du mollet, col rembourré.
		_tapered(knee, 0.06, 0.057, BOOT_SHAFT, Vector3(0.0, -SHIN_LENGTH + BOOT_SHAFT * 0.5, 0.004), _m_boot)
		_tapered(knee, 0.064, 0.062, 0.022, Vector3(0.0, top - 0.004, 0.004), _m_boot)
		# Languette et laçage croisé sur le devant, crochets sur les côtés.
		_box(knee, Vector3(0.036, BOOT_SHAFT - 0.02, 0.008), Vector3(0.0, -SHIN_LENGTH + BOOT_SHAFT * 0.5 + 0.01, -0.058), _m_sole)
		for i in 4:
			var y := -SHIN_LENGTH + 0.04 + i * 0.034
			for slant: float in [-0.55, 0.55]:
				_box(knee, Vector3(0.05, 0.006, 0.005), Vector3(0.0, y, -0.064), _m_weapon).rotation.z = slant
			for x: float in [-0.026, 0.026]:
				_box(knee, Vector3(0.008, 0.008, 0.01), Vector3(x, y + 0.012, -0.056), _m_weapon)
		# Pantalon bouffant rentré dans la tige.
		_tapered(knee, 0.054, 0.068, 0.045, Vector3(0.0, top + 0.012, 0.004), _muddy(_m_pants))
	# Cheville : comble la pliure entre la tige et le pied.
	_sphere(ankle, 0.058, Vector3(0.0, 0.0, 0.004), _m_boot)
	# Pied à facettes (`_boot_mesh`) : talon, cou-de-pied incliné, bout
	# arrondi ; semelle qui en suit le contour ; pare-pierres en caoutchouc.
	var sole := (0.03 if _dress == &"casual" else 0.024) if _civil else 0.03
	_mesh(ankle, _boot_mesh(&"upper", sole), Vector3.ZERO, _m_boot).name = "BootUpper"
	_mesh(ankle, _boot_mesh(&"sole", sole), Vector3.ZERO, _m_sole).name = "BootSole"
	if not _civil:
		_mesh(ankle, _boot_mesh(&"toe", sole), Vector3.ZERO, _m_sole)
		# Laçage du cou-de-pied : barrettes posées sur le dessus du pied.
		for z: float in [-0.025, -0.05, -0.075]:
			_box(ankle, Vector3(0.034, 0.004, 0.006), Vector3(0.0, _boot_top(z) + 0.001, z), _m_weapon)
	if not _civil:
		# Crans sous la semelle (visibles quand le pied se dresse).
		for i in 6:
			_box(ankle, Vector3(0.096, 0.006, 0.012), Vector3(0.0, BOOT_SOLE - 0.002, -0.15 + i * 0.036), _m_weapon)
	if _dress == &"diver":
		# Palme : chausson et voilure, portée dans l'eau seulement.
		var fin := _pivot(ankle, Vector3.ZERO, "Fin")
		_box(fin, Vector3(0.125, 0.07, 0.2), Vector3(0.0, -0.045, -0.09), _m_sole)
		var blade := _box(fin, Vector3(0.19, 0.014, 0.42), Vector3(0.0, -0.062, -0.38), _m_sole)
		blade.name = "Blade"
		for x: float in [-0.092, 0.092]:
			_box(fin, Vector3(0.012, 0.03, 0.44), Vector3(x, -0.058, -0.37), _m_weapon)
		fin.visible = false
		_swim_parts.append(fin)


func _build_torso() -> void:
	_torso = _pivot(_hips, Vector3.ZERO, "Torso")
	# Buste sculpté (`BodyMesh`) : bassin et fessiers (pantalon) sous le
	# ceinturon, puis taille, côtes, pectoraux ou poitrine, omoplates,
	# trapèzes jusqu'au cou. Femme : épaules et taille plus étroites,
	# hanches plus larges.
	# Bassin déformé par le squelette : le bas suit les hanches (et les
	# cuisses), le haut le buste qui se penche ou pivote au-dessus.
	_skinned(BodyMesh.torso_skinned(_female, -INF, TORSO_SPLIT, _bulk, PELVIS_BLEND), [_torso, _hips], _torso, _shaded(_m_pants), "Pelvis")
	_limb(_torso, BodyMesh.torso(_female, TORSO_SPLIT, INF, _bulk), _shaded(_m_top)).name = "Chest"
	# Ceinturon (boucle, poche).
	_limb(_torso, BodyMesh.band(_female, 0.0575, 0.1125, 0.009, _bulk), _m_gear).name = "Belt"
	_box(_torso, Vector3(0.06, 0.045, 0.02), Vector3(0.0, 0.085, _chest_front(0.085, 0.0) - 0.014), _m_weapon)
	if not _civil:
		_box(_torso, Vector3(0.07, 0.09, 0.06), Vector3(-0.2, 0.05, 0.0), _m_gear)
	# Col de la veste : ovale comme le cou, qu'il entoure avec un peu de
	# jeu (sinon leurs facettes se croisent en dents de scie).
	var collar := _tapered(_torso, 0.057 * (0.88 if _female else 1.0), 0.071 * (0.9 if _female else 1.0), 0.04, Vector3(0.0, 0.575, 0.004), _m_top)
	collar.name = "Collar"
	collar.scale.z = 1.15
	var front := -0.12
	if _wears(&"vest") and not _guard_look.is_empty():
		front = -0.16
		_build_chest_rig()
	elif _wears(&"vest") and _recon:
		front = _build_recon_rig()
	elif _wears(&"vest"):
		front = _build_plate_carrier()
	elif _dress == &"suit":
		_build_suit()
	elif _dress == &"casual":
		_build_casual()
	elif _dress == &"diver":
		_build_rebreather()
	else:
		# Sans gilet : poche de poitrine et écusson sur la veste, chargeurs au
		# ceinturon.
		_box(_torso, Vector3(0.1, 0.09, 0.02), Vector3(0.09, 0.4, -0.122), _m_top)
		_box(_torso, Vector3(0.07, 0.03, 0.01), Vector3(0.09, 0.465, -0.122), _m_team)
		for x: float in [-0.07, 0.07]:
			var pouch := _chest_front(0.085, x) - 0.034
			_box(_torso, Vector3(0.07, 0.12, 0.05), Vector3(x, 0.03, pouch), _m_gear)
			_box(_torso, Vector3(0.05, 0.03, 0.03), Vector3(x, 0.1, pouch), _m_weapon)
	var back := 0.15 if _wears(&"vest") else 0.12
	if _wears(&"backpack") and _recon:
		_build_recon_pack(back)
		back += 0.05
	elif _wears(&"backpack"):
		# Sac d'assaut : corps rembourré resserré en haut, rabat, poche
		# avant gonflée, poches latérales, sangles de compression, poignée.
		var pack := _pivot(_torso, Vector3.ZERO, "Backpack")
		var edge := _mat(_gear_tone().darkened(0.35), 0.9)
		_padded(pack, Vector3(0.30, 0.36, 0.14), Vector3(0.0, 0.34, back + 0.06), _m_gear, 0.1).name = "PackBody"
		_padded(pack, Vector3(0.27, 0.06, 0.15), Vector3(0.0, 0.52, back + 0.065), _m_gear)
		_padded(pack, Vector3(0.22, 0.15, 0.05), Vector3(0.0, 0.27, back + 0.15), _m_gear, 0.12).name = "FrontPocket"
		for side: float in [-1.0, 1.0]:
			_padded(pack, Vector3(0.045, 0.15, 0.09), Vector3(0.165 * side, 0.26, back + 0.06), _m_gear, 0.1)
			_box(pack, Vector3(0.018, 0.3, 0.004), Vector3(0.085 * side, 0.34, back + 0.178), edge)
		_box(pack, Vector3(0.08, 0.02, 0.025), Vector3(0.0, 0.56, back + 0.02), edge).name = "PackHandle"
		back += 0.03
	if _wears(&"radio"):
		# Radio et antenne, sur le sac ou à l'épaule.
		var radio := _pivot(_torso, Vector3.ZERO, "Radio")
		_box(radio, Vector3(0.07, 0.16, 0.05), Vector3(-0.12, 0.47, back), _m_weapon)
		_cylinder(radio, 0.006, 0.38, Vector3(-0.12, 0.72, back), _m_weapon)
	if _multicam:
		_build_mc_protection(front)
	_build_equipment(front)
	_build_specialty(front, back)


## Galbe des plaques (m de recul par m² d'écart à l'axe) : celui du buste.
const PLATE_CURVE := 1.6
## Plaques : demi-largeur, bas, haut, épaisseur ; échancrure des coins du
## haut (largeur, hauteur) de la plaque avant, qui dégage les épaules.
const PLATE_FRONT := [0.135, 0.245, 0.555, 0.028]
const PLATE_BACK := [0.142, 0.22, 0.56, 0.028]
const PLATE_CUT := Vector2(0.05, 0.07)


## Gilet porte-plaques : plaques galbées (coins du haut échancrés devant),
## posées sur le buste sans le traverser ; ceinture élastique dessous,
## bretelles rembourrées par-dessus les trapèzes, trois porte-chargeurs à
## rabat qui suivent le galbe, poche utilitaire, écusson ; dans le dos,
## rangées de sangles et poignée de traction. Rend le devant de la plaque
## (z), où s'accroche l'équipement.
## Recycleur ventral du nageur de combat : sac respiratoire sur la poitrine,
## bouteille d'oxygène en travers dessous, tuyaux annelés vers l'embout,
## sangles ; ceinture de lest.
func _build_rebreather() -> void:
	var unit := _pivot(_torso, Vector3.ZERO, "Rebreather")
	var front := _chest_front(0.36, 0.0)
	var dark := _mat(Color(0.05, 0.05, 0.055), 0.6)
	var bag := _mat(Color(0.2, 0.22, 0.2), 0.85)
	var metal := _mat(Color(0.32, 0.34, 0.36), 0.35, 0.8)
	_box(unit, Vector3(0.25, 0.2, 0.075), Vector3(0.0, 0.36, front - 0.04), bag)
	_box(unit, Vector3(0.19, 0.15, 0.02), Vector3(0.0, 0.36, front - 0.085), dark)
	var bottle := _capsule(unit, 0.034, 0.24, Vector3(0.0, 0.225, front - 0.045), metal)
	bottle.rotation.z = PI / 2.0
	bottle.name = "Bottle"
	_cylinder(unit, 0.018, 0.03, Vector3(0.135, 0.225, front - 0.045), dark).rotation.z = PI / 2.0
	for x: float in [-0.085, 0.085]:
		# Tuyau annelé du sac à l'embout, sangle par-dessus l'épaule.
		var hose := _capsule(unit, 0.018, 0.2, Vector3(x * 0.8, 0.53, front - 0.035), dark)
		hose.rotation = Vector3(0.25, 0.0, -signf(x) * 0.3)
		_box(unit, Vector3(0.035, 0.2, 0.012), Vector3(x * 1.3, 0.5, front + 0.012), _m_gear).rotation.x = 0.35
	# Ceinture de lest.
	for x: float in [-0.11, 0.0, 0.11]:
		_box(unit, Vector3(0.06, 0.05, 0.03), Vector3(x, 0.085, _chest_front(0.085, x) - 0.02), metal)


func _build_plate_carrier() -> float:
	var vest := _pivot(_torso, Vector3.ZERO, "Vest")
	var scale := 0.93 if _female else 1.0
	var front_half: float = PLATE_FRONT[0] * scale
	var back_half: float = PLATE_BACK[0] * scale
	var recess := plate_recess(_female, _bulk)
	var front_z := recess.x
	var back_z := recess.y
	var edge := _mat(_gear_tone().darkened(0.35), 0.9)
	var outer_front := front_z - PLATE_FRONT[3]
	var armored := _body_armor()
	if armored:
		# Gilet pare-balles de l'armure Multicam : plaques, ceinture et
		# bretelles d'une pièce ; poches et écussons posés sur sa plaque avant.
		var fit := _armor_fit(0.38)
		_armor_piece(&"Vest", vest, fit, edge).name = "ArmorVest"
		outer_front = (fit * Vector3(0.0, 0.0, plate_recess(false, 1.0).x - PLATE_FRONT[3])).z
	else:
		_build_carrier_shell(vest, front_half, back_half, front_z, back_z, scale, edge)
	# Porte-chargeurs à rabat, tournés selon le galbe de la plaque.
	for i in 3:
		var x := (float(i) - 1.0) * 0.088 * scale
		var z := outer_front + x * x * PLATE_CURVE
		var pouch := _pivot(vest, Vector3(x, 0.32, z), "MagPouch")
		pouch.rotation.y = -atan(2.0 * PLATE_CURVE * x)
		_padded(pouch, Vector3(0.078, 0.14, 0.042), Vector3(0.0, 0.0, -0.021), _m_gear)
		if _multicam:
			# Poche ouverte : chargeur coyote qui dépasse, cordon élastique et
			# sa tirette.
			var polymer := _mat(Color(0.44, 0.37, 0.26), 0.6)
			_padded(pouch, Vector3(0.058, 0.05, 0.026), Vector3(0.0, 0.088, -0.02), polymer).name = "Magazine"
			_padded(pouch, Vector3(0.062, 0.01, 0.03), Vector3(0.0, 0.116, -0.02), polymer)
			for k in 2:
				_padded(pouch, Vector3(0.06, 0.003, 0.028), Vector3(0.0, 0.094 + 0.01 * k, -0.02), _m_dark)
			_padded(pouch, Vector3(0.07, 0.006, 0.006), Vector3(0.0, 0.074, -0.044), edge)
			_padded(pouch, Vector3(0.012, 0.03, 0.006), Vector3(0.0, 0.094, -0.044), edge)
			continue
		_padded(pouch, Vector3(0.056, 0.03, 0.03), Vector3(0.0, 0.08, -0.018), _m_weapon)
		_padded(pouch, Vector3(0.082, 0.04, 0.046), Vector3(0.0, 0.07, -0.023), _m_gear).rotation.x = -0.12
		_padded(pouch, Vector3(0.02, 0.022, 0.004), Vector3(0.0, 0.055, -0.047), edge)
	# Poche utilitaire au-dessus, écusson.
	if _multicam:
		# Pas de poche au-dessus des chargeurs : écussons cousus sur le haut de
		# la plaque (casque spartiate rouge, bandeau jaune et noir), écusson
		# d'équipe au-dessus (sur la bavette du col balistique s'il le porte).
		if not (armored and _wears(&"neck_guard")):
			_padded(vest, Vector3(0.075, 0.03, 0.008), Vector3(0.0, 0.515, outer_front - 0.003), _m_team)
		_padded(vest, Vector3(0.042, 0.05, 0.006), Vector3(-0.04, 0.455, outer_front - 0.003), _mat(Color(0.28, 0.25, 0.2), 0.8))
		_padded(vest, Vector3(0.024, 0.034, 0.004), Vector3(-0.04, 0.457, outer_front - 0.007), _m_red)
		_padded(vest, Vector3(0.06, 0.03, 0.006), Vector3(0.04, 0.455, outer_front - 0.003), _mat(Color(0.86, 0.66, 0.1), 0.7))
		_padded(vest, Vector3(0.05, 0.008, 0.004), Vector3(0.04, 0.455, outer_front - 0.007), _m_dark)
	else:
		var admin := _padded(vest, Vector3(0.15, 0.065, 0.026), Vector3(0.0, 0.43, outer_front - 0.013), _m_gear)
		admin.name = "AdminPouch"
		_padded(vest, Vector3(0.075, 0.032, 0.008), Vector3(0.0, 0.49, outer_front - 0.003), _m_team)
	return outer_front


## Recul (z) des plaques avant et arrière du gilet : juste devant (derrière)
## le point le plus saillant du buste qu'elles couvrent.
static func plate_recess(female: bool, bulk: float) -> Vector2:
	var scale := 0.93 if female else 1.0
	var front_half: float = PLATE_FRONT[0] * scale
	var front_z := 0.0
	var back_z := 0.0
	for i in 9:
		var x := lerpf(-front_half, front_half, i / 8.0)
		for j in 7:
			var y := lerpf(PLATE_FRONT[1], PLATE_FRONT[2] - PLATE_CUT.y, j / 6.0)
			front_z = minf(front_z, BodyMesh.torso_front(y, x, female, bulk) - x * x * PLATE_CURVE)
			var yb := lerpf(PLATE_BACK[1], PLATE_BACK[2], j / 6.0)
			back_z = maxf(back_z, BodyMesh.torso_back(yb, x, female, bulk) + x * x * PLATE_CURVE)
	return Vector2(front_z - 0.004, back_z + 0.004)


## Coque du gilet porte-plaques : ceinture, plaques, bretelles, sangles et
## poignée du dos.
func _build_carrier_shell(vest: Node3D, front_half: float, back_half: float, front_z: float, back_z: float, scale: float, edge: Material) -> void:
	_limb(vest, BodyMesh.band(_female, 0.145, 0.27, 0.016, _bulk), _m_gear).name = "Cummerbund"
	var plate := _plate_mesh(front_half, PLATE_FRONT[1], PLATE_FRONT[2], PLATE_FRONT[3], PLATE_CUT * scale, front_z, -1.0)
	_mesh(vest, plate, Vector3.ZERO, _m_gear).name = "FrontPlate"
	_mesh(vest, _plate_mesh(back_half, PLATE_BACK[1], PLATE_BACK[2], PLATE_BACK[3], Vector2(0.025, 0.03), back_z, 1.0), Vector3.ZERO, _m_gear).name = "BackPlate"
	var outer_back := back_z + PLATE_BACK[3]
	# Bretelles : du haut de la plaque avant, par-dessus le trapèze, au haut
	# de la plaque arrière ; rembourrées.
	for side: float in [-1.0, 1.0]:
		var x := (front_half - PLATE_CUT.x * scale - 0.03) * side
		var path := [
			Vector3(x, PLATE_FRONT[2] - 0.01, front_z - 0.012),
			Vector3(x, 0.592, -0.055),
			Vector3(x * 1.05, 0.606, 0.005),
			Vector3(x * 1.08, 0.592, 0.065),
			Vector3(x * 1.1, PLATE_BACK[2] - 0.01, back_z + 0.012),
		]
		for k in path.size() - 1:
			_strap(path[k], path[k + 1], 0.058, 0.018, _m_gear, vest)
	# Dos : rangées de sangles et poignée de traction en haut.
	for k in 4:
		var y := 0.28 + 0.06 * k
		_mesh(vest, _plate_mesh(back_half - 0.012, y - 0.009, y + 0.009, 0.004, Vector2.ZERO, outer_back, 1.0), Vector3.ZERO, edge)
	var handle := _padded(vest, Vector3(0.1, 0.022, 0.03), Vector3(0.0, PLATE_BACK[2] - 0.015, outer_back + 0.012), edge)
	handle.name = "DragHandle"


## Plaque galbée : contour rectangulaire de demi-largeur `half`, de
## `bottom` à `top`, coins du haut échancrés de `cut` ; face intérieure à
## `inner` (z) sur l'axe, reculant vers les bords (`PLATE_CURVE`) ;
## `thickness` vers `facing` (-1 : devant, 1 : dans le dos).
func _plate_mesh(half: float, bottom: float, top: float, thickness: float, cut: Vector2, inner: float, facing: float) -> ArrayMesh:
	# Peu de colonnes : le galbe se lit en facettes (style low poly).
	const COLUMNS := 6
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var depth := func(x: float, out: bool) -> float:
		return inner - facing * x * x * PLATE_CURVE + (facing * thickness if out else 0.0)
	var height := func(x: float) -> float:
		if cut.x <= 0.0:
			return top
		return top - cut.y * clampf((absf(x) - (half - cut.x)) / cut.x, 0.0, 1.0)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> void:
		var corners := [a, b, c, a, c, d]
		if (b - a).cross(c - a).dot(outward) > 0.0:
			corners = [a, c, b, a, d, c]
		for v: Vector3 in corners:
			tool.add_vertex(v)
	var xs: Array[float] = []
	for i in COLUMNS + 1:
		xs.append(lerpf(-half, half, float(i) / COLUMNS))
	if cut.x > 0.0:
		for x: float in [-(half - cut.x), half - cut.x]:
			xs.append(x)
		xs.sort()
	tool.set_smooth_group(0xFFFFFFFF)
	for i in xs.size() - 1:
		var x0 := xs[i]
		var x1 := xs[i + 1]
		for out: bool in [false, true]:
			var z0: float = depth.call(x0, out)
			var z1: float = depth.call(x1, out)
			var normal := Vector3(0.0, 0.0, facing if out else -facing)
			quad.call(Vector3(x0, bottom, z0), Vector3(x1, bottom, z1), Vector3(x1, height.call(x1), z1), Vector3(x0, height.call(x0), z0), normal)
	for i in xs.size() - 1:
		var x0 := xs[i]
		var x1 := xs[i + 1]
		var a := Vector3(x0, height.call(x0), depth.call(x0, false))
		var b := Vector3(x1, height.call(x1), depth.call(x1, false))
		var up := Vector3(-(b.y - a.y), b.x - a.x, 0.0).normalized()
		quad.call(a, b, Vector3(x1, b.y, depth.call(x1, true)), Vector3(x0, a.y, depth.call(x0, true)), up)
		quad.call(Vector3(x0, bottom, depth.call(x0, false)), Vector3(x1, bottom, depth.call(x1, false)), Vector3(x1, bottom, depth.call(x1, true)), Vector3(x0, bottom, depth.call(x0, true)), Vector3.DOWN)
	for x: float in [-half, half]:
		var top_y: float = height.call(x)
		quad.call(Vector3(x, bottom, depth.call(x, false)), Vector3(x, top_y, depth.call(x, false)), Vector3(x, top_y, depth.call(x, true)), Vector3(x, bottom, depth.call(x, true)), Vector3(signf(x), 0.0, 0.0))
	tool.generate_normals()
	return tool.commit()


## Grappin emporté : rouleau de corde au flanc gauche, griffes repliées
## au-dessus.
func _build_grapnel() -> void:
	if not (carries_grapnel or (outfit != null and outfit.grapnel > 0)):
		return
	var kit := _pivot(_torso, Vector3.ZERO, "Grapnel")
	var back := 0.14 if _wears(&"vest") else 0.11
	var coil := MeshInstance3D.new()
	coil.name = "Coil"
	coil.mesh = LowPoly.torus(0.075, 0.125, 14, 6)
	coil.material_override = _mat(Color(0.55, 0.47, 0.3), 1.0)
	coil.position = Vector3(-0.2, 0.12, back)
	coil.rotation = Vector3(0.0, 0.0, PI / 2.0)
	kit.add_child(coil)
	var steel := _mat(Color(0.3, 0.32, 0.34), 0.4, 0.8)
	_cylinder(kit, 0.015, 0.16, Vector3(-0.2, 0.27, back), steel)


## Bouclier balistique : panneau, rebord, hublot de visée, bande
## réfléchissante et poignée à l'arrière ; dans le dos au départ.
func _build_shield() -> void:
	if not (carries_shield or (outfit != null and outfit.shield > 0)):
		return
	var back := 0.15 if _wears(&"vest") else 0.12
	if _wears(&"backpack"):
		back += 0.17
	_shield_back = Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.32, back + 0.03))
	_shield = _pivot(_torso, Vector3.ZERO, "Shield")
	_shield.transform = _shield_back
	var panel := _mat(Color(0.11, 0.11, 0.12), 0.55, 0.25)
	var rim := _mat(Color(0.05, 0.05, 0.05), 0.9)
	var glass := _mat(Color(0.12, 0.2, 0.26), 0.08, 0.7)
	var w := SHIELD_SIZE.x
	var h := SHIELD_SIZE.y
	_box(_shield, Vector3(w, h, 0.025), Vector3.ZERO, panel).name = "Panel"
	for side: float in [-1.0, 1.0]:
		_box(_shield, Vector3(0.02, h + 0.02, 0.035), Vector3((w * 0.5) * side, 0.0, 0.0), rim)
		_box(_shield, Vector3(w, 0.02, 0.035), Vector3(0.0, (h * 0.5) * side, 0.0), rim)
	# Hublot à hauteur des yeux, bande d'identification.
	_box(_shield, Vector3(0.26, 0.075, 0.03), Vector3(0.0, 0.31, 0.0), glass).name = "Viewport"
	_box(_shield, Vector3(0.42, 0.035, 0.006), Vector3(0.0, -0.05, -0.016), _m_team)
	# Poignée verticale et brassière, à l'arrière.
	_box(_shield, Vector3(0.03, 0.14, 0.03), SHIELD_HANDLE, rim)
	for y: float in [-0.07, 0.07]:
		_box(_shield, Vector3(0.025, 0.02, 0.06), Vector3(0.0, y, 0.035), rim)
	_box(_shield, Vector3(0.12, 0.03, 0.04), Vector3(0.0, -0.2, 0.04), rim)


## Fait passer le bouclier du dos à l'avant (par le flanc gauche) selon
## `shield_raised`. Devant, il est tenu dans l'axe du corps, quels que
## soient l'inclinaison et l'épaulement du buste. Renvoie sa levée (0 à 1).
func _update_shield(delta: float, prone: bool) -> float:
	if _shield == null:
		return 0.0
	# Le bouclier attend que l'arme principale ait quitté les mains.
	var hands_free := _sidearm_built or _sling >= 0.95 or not is_armed
	_shield_up = move_toward(_shield_up, 1.0 if shield_raised and not prone and not is_dead and hands_free else 0.0, delta / SHIELD_TIME)
	var up := smoothstep(0.0, 1.0, _shield_up)
	var to_torso := (_body.transform * _hips.transform * _torso.transform).affine_inverse()
	var front := to_torso * Transform3D(Basis.IDENTITY, Vector3(-0.04, _hips.position.y + 0.36, -0.44))
	var side := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-0.34, 0.3, 0.0))
	if up < 0.5:
		_shield.transform = _shield_back.interpolate_with(side, up * 2.0)
	else:
		_shield.transform = side.interpolate_with(front, up * 2.0 - 1.0)
	return up


## Vrai si le bouclier est levé.
func is_shield_up() -> bool:
	return _shield != null and _shield_up >= SHIELD_GUARD


## Point où le tir `from` → `to` frappe le bouclier levé (tireur devant,
## cible derrière), ou `Vector3.INF`.
func shield_blocks(from: Vector3, to: Vector3) -> Vector3:
	if not is_shield_up() or not _shield.is_inside_tree():
		return Vector3.INF
	var frame := _shield.global_transform
	var a := frame.affine_inverse() * from
	var b := frame.affine_inverse() * to
	if a.z >= 0.0 or b.z < 0.0:
		return Vector3.INF
	var hit := a.lerp(b, a.z / (a.z - b.z))
	if absf(hit.x) > SHIELD_SIZE.x * 0.5 or absf(hit.y) > SHIELD_SIZE.y * 0.5:
		return Vector3.INF
	return frame * hit


## Costume d'un civil : chemise dans l'encolure en V de la veste, col à
## pointes, cravate (nœud, pan qui s'élargit, rayures en biais), revers qui
## la recouvrent au bas du V, boutons et pochette. Les pièces épousent le
## buste (`_chest_panel`).
func _build_suit() -> void:
	var suit := _pivot(_torso, Vector3.ZERO, "Suit")
	var lapel_material := _mat((_m_top.albedo_color as Color).darkened(0.18), 0.55)
	var tie_material := _tie_material()
	# Chemise : de l'encolure à la pointe du V.
	_chest_panel(suit, [[0.565, -0.046, 0.046], [0.52, -0.052, 0.052], [0.44, -0.03, 0.03], [0.355, -0.004, 0.004]], 0.002, 0.0, _m_white)
	# Col de chemise autour du cou, au-dessus de celui de la veste.
	_tapered(suit, 0.071, 0.083, 0.03, Vector3(0.0, 0.576, 0.004), _m_white)
	# Col : pointes de part et d'autre du nœud.
	for side: float in [-1.0, 1.0]:
		var rows := [[0.566, 0.012, 0.046], [0.545, 0.014, 0.036], [0.515, 0.024, 0.028]]
		var point := []
		for row: Array in rows:
			point.append([row[0], row[1] * side if side > 0.0 else -row[2], row[2] * side if side > 0.0 else -row[1]])
		_chest_panel(suit, point, 0.013, 0.006, _m_white)
	# Nœud, plus large en haut, bombé ; puis le pan qui s'élargit vers le bas.
	_chest_panel(suit, [[0.56, -0.019, 0.019], [0.54, -0.017, 0.017], [0.522, -0.01, 0.01]], 0.016, 0.012, tie_material)
	_chest_panel(suit, [[0.524, -0.009, 0.009], [0.45, -0.018, 0.018], [0.35, -0.024, 0.024]], 0.008, 0.004, tie_material)
	# Revers : du col à la pointe du V, par-dessus les bords de la cravate ;
	# ils se croisent en bas (veste boutonnée) et en cachent le bout.
	for side: float in [-1.0, 1.0]:
		var rows := [[0.56, 0.05, 0.095], [0.5, 0.036, 0.1], [0.43, 0.02, 0.085], [0.375, 0.006, 0.05], [0.33, -0.014, 0.03]]
		var lapel := []
		for row: Array in rows:
			lapel.append([row[0], row[1] if side > 0.0 else -row[2], row[2] if side > 0.0 else -row[1]])
		_chest_panel(suit, lapel, 0.0125 if side > 0.0 else 0.012, 0.004, lapel_material)
	for y: float in [0.31, 0.24]:
		_sphere(suit, 0.009, Vector3(0.0, y, _chest_front(y, 0.0) - 0.004), _m_weapon)
	var pocket_x := -0.105
	_box(suit, Vector3(0.045, 0.016, 0.008), Vector3(pocket_x, 0.44, _chest_front(0.44, pocket_x) - 0.004), _m_white)


## Profondeur (z) du devant du buste à la hauteur `y` et à l'écart `x` de
## l'axe : la taille (y ≤ 0.3), la poitrine (cône du torse aplati), qui
## s'incurve vers les côtés et remonte vers le cou au-dessus des épaules ; la
## poitrine d'une femme.
func _chest_front(y: float, x: float) -> float:
	return BodyMesh.torso_front(y, x, _female, _bulk)


## Pièce plaquée sur le buste : contour donné par rangées [y, x gauche, x
## droit] (de haut en bas), à `offset` devant la poitrine, avec une tranche
## de `depth` vers l'arrière (épaisseur vue de profil). UV en mètres.
func _chest_panel(parent: Node3D, rows: Array, offset: float, depth: float, material: Material) -> MeshInstance3D:
	const STEPS := 4
	var grid: Array = []
	for r in rows.size() - 1:
		var a: Array = rows[r]
		var b: Array = rows[r + 1]
		for s in STEPS:
			var f := float(s) / STEPS
			grid.append([lerpf(a[0], b[0], f), lerpf(a[1], b[1], f), lerpf(a[2], b[2], f)])
	grid.append(rows[rows.size() - 1])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front := func(y: float, x: float, back: float) -> Vector3:
		return Vector3(x, y, _chest_front(y, x) - offset + back)
	var quad := func(p: Array) -> void:
		for i: int in [0, 2, 1, 0, 3, 2]:
			var v: Vector3 = p[i]
			tool.set_uv(Vector2(v.x, -v.y) * 40.0)
			tool.add_vertex(v)
	for g in grid.size() - 1:
		var a: Array = grid[g]
		var b: Array = grid[g + 1]
		const COLUMNS := 3
		for c in COLUMNS:
			var fa := float(c) / COLUMNS
			var fb := float(c + 1) / COLUMNS
			quad.call([front.call(a[0], lerpf(a[1], a[2], fa), 0.0), front.call(a[0], lerpf(a[1], a[2], fb), 0.0),
				front.call(b[0], lerpf(b[1], b[2], fb), 0.0), front.call(b[0], lerpf(b[1], b[2], fa), 0.0)])
		if depth > 0.0:
			for edge: int in [1, 2]:
				var top: Vector3 = front.call(a[0], a[edge], 0.0)
				var bottom: Vector3 = front.call(b[0], b[edge], 0.0)
				var walls := [top, bottom, bottom + Vector3.BACK * depth, top + Vector3.BACK * depth]
				if edge == 1:
					walls.reverse()
				quad.call(walls)
	if depth > 0.0:
		var first: Array = grid[0]
		var left: Vector3 = front.call(first[0], first[1], 0.0)
		var right: Vector3 = front.call(first[0], first[2], 0.0)
		quad.call([left, left + Vector3.BACK * depth, right + Vector3.BACK * depth, right])
	tool.generate_normals()
	return _mesh(parent, tool.commit(), Vector3.ZERO, material)


## Soie de la cravate : couleur tirée de l'apparence (toujours la même pour
## un même civil), rayures en biais plus claires.
func _tie_material() -> StandardMaterial3D:
	const COLORS: Array[Color] = [Color(0.45, 0.08, 0.1), Color(0.1, 0.16, 0.36), Color(0.12, 0.26, 0.16), Color(0.5, 0.38, 0.12), Color(0.3, 0.1, 0.32)]
	var index := 0
	if outfit:
		index = (outfit.skin * 7 + outfit.hair_color * 3 + String(outfit.hair_style).length()) % COLORS.size()
	var base := COLORS[index]
	var stripe := base.lightened(0.35)
	var image := Image.create(16, 16, false, Image.FORMAT_RGB8)
	for y in 16:
		for x in 16:
			image.set_pixel(x, y, stripe if (x + y) % 8 < 2 else base)
	var material := _mat(Color.WHITE, 0.4)
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material.uv1_scale = Vector3(0.5, 0.5, 1.0)
	return material


## Tenue décontractée : blouson ouvert (couleur du haut) sur un t-shirt
## chiné à col rond. Les bords du blouson ont leur épaisseur et leur
## fermeture éclair ; poches de poitrine à rabat, col montant et bas côtelés.
## Les pièces épousent le buste (`_chest_panel`).
func _build_casual() -> void:
	var casual := _pivot(_torso, Vector3.ZERO, "Casual")
	var tee := _mat(Color(0.7, 0.71, 0.7), 0.95)
	var jacket := _m_top
	var rib := _mat((_m_top.albedo_color as Color).darkened(0.3), 0.9)
	var zip := _mat(Color(0.15, 0.15, 0.15), 0.35, 0.7)
	# T-shirt, de l'encolure au bas du blouson ; col rond.
	_chest_panel(casual, [[0.562, -0.044, 0.044], [0.52, -0.056, 0.056], [0.3, -0.056, 0.056], [0.13, -0.056, 0.056]], 0.002, 0.0, tee)
	_tapered(casual, 0.068, 0.075, 0.016, Vector3(0.0, 0.566, 0.002), tee)
	# Col montant du blouson, ouvert devant : en arrière du t-shirt.
	var collar := _tapered(casual, 0.083, 0.094, 0.05, Vector3(0.0, 0.575, 0.032), rib)
	collar.scale.z = 0.86
	for side: float in [-1.0, 1.0]:
		var edge := func(rows: Array) -> Array:
			var out := []
			for row: Array in rows:
				out.append([row[0], row[1] * side if side > 0.0 else -row[2], row[2] * side if side > 0.0 else -row[1]])
			return out
		# Pan du blouson : bord ouvert, épaisseur visible, qui s'écarte vers le
		# haut ; fermeture éclair sur la tranche.
		_chest_panel(casual, edge.call([[0.562, 0.042, 0.1], [0.5, 0.036, 0.11], [0.3, 0.034, 0.11], [0.13, 0.036, 0.11]]), 0.007, 0.007, jacket)
		_chest_panel(casual, edge.call([[0.56, 0.039, 0.045], [0.5, 0.033, 0.039], [0.3, 0.031, 0.037], [0.13, 0.033, 0.039]]), 0.0075, 0.0, zip)
		# Poche de poitrine : rabat en relief et son bouton-pression.
		_chest_panel(casual, edge.call([[0.455, 0.06, 0.11], [0.43, 0.062, 0.108]]), 0.012, 0.005, rib)
		var snap_x := 0.085 * side
		_sphere(casual, 0.006, Vector3(snap_x, 0.437, _chest_front(0.437, snap_x) - 0.014), zip)
	# Bas côtelé du blouson, au-dessus de la ceinture.
	_limb(casual, BodyMesh.band(_female, 0.1075, 0.1425, 0.009, _bulk), rib)


## Lunettes de soleil enveloppantes : écran miroir en deux verres, monture
## noire mate, branches jusqu'aux oreilles.
# --- Tenue Multicam : protections et accessoires -------------------------------

## Protections et accessoires de la tenue Multicam (photos de référence) :
## protège-cou monté sur le gilet (col rembourré qui remonte jusqu'au menton,
## bavette sur le haut des plaques), ceinturon de combat rembourré et ses
## poches, protection d'entrejambe suspendue sous la boucle, poche radio et
## poche de vidage. `front` : devant des plaques (z).
func _build_mc_protection(_front: float) -> void:
	var kit := _pivot(_torso, Vector3.ZERO, "MulticamKit")
	var edge := _mat(_gear_tone().darkened(0.35), 0.9)
	if _recon:
		_build_recon_kit(kit, edge)
		return
	# Col balistique (`body_armor.glb`) : col montant, abaissé devant, bavette
	# en pointe sur le haut du gilet, écusson d'équipe sur la bavette.
	if _wears(&"neck_guard"):
		var neck := _armor_piece(&"NeckGuard", kit, _armor_fit(0.52), edge)
		_padded(neck.get_parent(), Vector3(0.05, 0.026, 0.006), ARMOR_BIB_PATCH, _m_team).name = "BibPatch"
	# Ceinturon de combat : ceinture rembourrée par-dessus le ceinturon, sangle
	# intérieure plus sombre, boucle.
	_limb(kit, BodyMesh.band(_female, 0.04, 0.125, 0.024, _bulk), _m_gear).name = "BattleBelt"
	_limb(kit, BodyMesh.band(_female, 0.074, 0.094, 0.03, _bulk), edge)
	var belt_front := _chest_front(0.08, 0.0) - 0.03
	_box(kit, Vector3(0.07, 0.05, 0.016), Vector3(0.0, 0.082, belt_front - 0.004), _m_dark).name = "Buckle"
	# Poches du ceinturon : deux porte-chargeurs de pistolet à gauche, poche
	# utilitaire à droite, poche de vidage roulée dans le dos à gauche.
	for i in 2:
		var x := -0.1 - 0.042 * i
		var pouch := _pivot(kit, Vector3(x, 0.07, _chest_front(0.08, x) - 0.03), "PistolMagPouch")
		pouch.rotation.y = 0.35 + 0.25 * i
		_box(pouch, Vector3(0.036, 0.085, 0.03), Vector3.ZERO, _m_gear)
		_box(pouch, Vector3(0.028, 0.022, 0.02), Vector3(0.0, 0.05, 0.002), _m_coyote)
	var utility := _pivot(kit, Vector3(0.15, 0.06, _chest_front(0.08, 0.15) - 0.03), "UtilityPouch")
	utility.rotation.y = -0.6
	_box(utility, Vector3(0.08, 0.09, 0.045), Vector3.ZERO, _m_gear)
	_box(utility, Vector3(0.084, 0.03, 0.05), Vector3(0.0, 0.035, 0.0), _m_gear).rotation.x = -0.1
	var dump := _pivot(kit, Vector3(-0.14, 0.06, BodyMesh.torso_back(0.08, -0.14, _female, _bulk) + 0.03), "DumpPouch")
	dump.rotation.y = 0.5
	_ellipsoid(dump, 0.05, Vector3(1.3, 0.9, 0.7), Vector3.ZERO, _m_gear)
	# Poche radio sur la ceinture du gilet, à gauche, antenne courte.
	var radio := _pivot(kit, Vector3(-0.17, 0.25, 0.0), "VestRadio")
	_box(radio, Vector3(0.05, 0.12, 0.07), Vector3(-0.012, 0.0, 0.0), _m_gear)
	_box(radio, Vector3(0.04, 0.03, 0.05), Vector3(-0.012, 0.075, 0.0), _m_dark)
	_cylinder(radio, 0.005, 0.12, Vector3(-0.012, 0.15, 0.012), _m_dark)
	# Protection pelvienne (panneaux de hanche et arrière, sous le ceinturon)
	# et d'entrejambe (rabat suspendu à la boucle), sur le bassin.
	var pelvis := _pelvis_fit()
	if _wears(&"pelvic_guard"):
		_armor_piece(&"PelvicGuard", _hips, pelvis, edge)
	if _wears(&"groin_guard"):
		_groin_guard = _armor_piece(&"GroinGuard", _hips, pelvis, edge)


# --- Armure Multicam (`body_armor.glb`) ----------------------------------------

## Modèle de l'armure, fait par `tools/blender/body_armor.py` pour le torse
## d'un homme de corpulence 1, dans le repère du torse (origine aux hanches).
const BODY_ARMOR_PATH := "res://assets/models/body_armor/body_armor.glb"
## Écusson de la bavette du col (face de la bavette, relevée par le script).
const ARMOR_BIB_PATCH := Vector3(0.0, 0.535, -0.1469)
## Soulèvement du rabat d'entrejambe : part de l'angle de la cuisse la plus
## levée, puis part au-delà de `GROIN_LIFT_START` (la cuisse le rattrape).
const GROIN_LIFT_SHARE := 0.3
const GROIN_LIFT_START := 0.6
const GROIN_LIFT_EXTRA := 1.2
const GROIN_LIFT_MAX := 1.9
const GROIN_SIDE_SHARE := 0.5

## Maillages de l'armure par objet : [maillage, placement].
static var _armor_cache: Dictionary = {}


## Vrai si l'opérateur porte l'armure Multicam (tenue d'assaut, pas la
## reconnaissance) à la place des protections dessinées en code.
func _body_armor() -> bool:
	return _multicam and not _recon


static func _armor_data(piece: StringName) -> Array:
	if _armor_cache.is_empty():
		var root := (load(BODY_ARMOR_PATH) as PackedScene).instantiate()
		for node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh_node := node as MeshInstance3D
			var placed := mesh_node.transform
			var parent := mesh_node.get_parent()
			while parent != root and parent is Node3D:
				placed = (parent as Node3D).transform * placed
				parent = parent.get_parent()
			_armor_cache[StringName(mesh_node.name)] = [mesh_node.mesh, placed]
		root.free()
	return _armor_cache[piece]


## Pièce `piece` de l'armure sous `parent`, ajustée au corps par `fit` ;
## matériaux du modèle remplacés : toile (Camo), sangles (Strap), boucles
## (Hardware).
func _armor_piece(piece: StringName, parent: Node3D, fit: Transform3D, strap: Material) -> MeshInstance3D:
	var holder := _pivot(parent, Vector3.ZERO, "%sFit" % piece)
	holder.transform = fit
	var data := _armor_data(piece)
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = String(piece)
	mesh_node.mesh = data[0]
	mesh_node.transform = data[1]
	var materials := {"Camo": _m_gear, "Strap": strap, "Hardware": _m_dark}
	for i in mesh_node.mesh.get_surface_count():
		var source := mesh_node.mesh.surface_get_material(i)
		var key := source.resource_name if source else ""
		mesh_node.set_surface_override_material(i, materials.get(key, _m_gear))
	holder.add_child(mesh_node)
	return mesh_node


## Ajustement du gilet et du col au buste : largeur de la section à `y`,
## profondeur calée sur le recul des plaques (`plate_recess`).
func _armor_fit(y: float) -> Transform3D:
	var ref := plate_recess(false, 1.0)
	var own := plate_recess(_female, _bulk)
	var depth := (own.y - own.x) / (ref.y - ref.x)
	var width: float = BodyMesh._section_at(BodyMesh._torso_sections(_female, _bulk), y)[1] / BodyMesh._section_at(BodyMesh._torso_sections(false, 1.0), y)[1]
	return Transform3D(Basis.from_scale(Vector3(width, 1.0, depth)), Vector3(0.0, 0.0, own.x - depth * ref.x))


## Ajustement des protections du bassin : section sous le ceinturon.
func _pelvis_fit() -> Transform3D:
	const Y := 0.05
	var front := BodyMesh.torso_front(Y, 0.0, _female, _bulk)
	var back := BodyMesh.torso_back(Y, 0.0, _female, _bulk)
	var ref_front := BodyMesh.torso_front(Y, 0.0, false)
	var ref_back := BodyMesh.torso_back(Y, 0.0, false)
	var depth := (back - front) / (ref_back - ref_front)
	var width: float = BodyMesh._section_at(BodyMesh._torso_sections(_female, _bulk), Y)[1] / BodyMesh._section_at(BodyMesh._torso_sections(false, 1.0), Y)[1]
	return Transform3D(Basis.from_scale(Vector3(width, 1.0, depth)), Vector3(0.0, 0.0, front - depth * ref_front))


## Rabat d'entrejambe : pivote vers l'avant, à sa charnière, quand une cuisse
## se lève (coup de pied, genou, accroupi), pour ne pas la traverser.
func _update_groin_guard() -> void:
	if _groin_guard == null or _leg_l == null:
		return
	var thigh := maxf(_thigh_raise(_leg_l), _thigh_raise(_leg_r))
	var lift := minf(GROIN_LIFT_SHARE * thigh + maxf(thigh - GROIN_LIFT_START, 0.0) * GROIN_LIFT_EXTRA, GROIN_LIFT_MAX)
	_groin_guard.basis = Basis(Vector3.RIGHT, lift)


## Élévation (rad) de la cuisse `leg` dans le repère du bassin : vers l'avant,
## ou sur le côté pour une part (`GROIN_SIDE_SHARE`) ; nulle jambe en arrière.
static func _thigh_raise(leg: Node3D) -> float:
	var along := leg.basis * Vector3.DOWN
	var forward := atan2(-along.z, -along.y)
	var side := atan2(absf(along.x), -along.y)
	return maxf(maxf(forward, side * GROIN_SIDE_SHARE), 0.0)


# --- Tenue Multicam de reconnaissance (vidéo de référence) --------------------

## Toile olive de la cagoule, du masque et du chèche.
func _recon_olive(shade: float = 0.0) -> StandardMaterial3D:
	return _cloth(Color(0.25, 0.27, 0.19).darkened(shade))


## Masque grillagé olive sur le bas du visage : coque qui couvre le nez et
## la bouche, mailles en rangées plus sombres, sangle derrière les oreilles.
func _build_mesh_mask() -> void:
	var mask := _pivot(_head, Vector3.ZERO, "MeshMask")
	var olive := _recon_olive(0.15)
	var shell := _ellipsoid(mask, 0.085, Vector3(1.15, 0.8, 0.72), Vector3(0.0, 0.128, -0.058), olive)
	shell.name = "MaskShell"
	var holes := _mat(Color(0.08, 0.09, 0.07), 0.9)
	for k in 4:
		var y := 0.1 + 0.018 * k
		_box(mask, Vector3(0.085 - 0.01 * absf(k - 1.5), 0.005, 0.004), Vector3(0.0, y, -0.118 + 0.004 * absf(k - 1.5)), holes)
	for side: float in [-1.0, 1.0]:
		_strap(Vector3(0.08 * side, 0.15, -0.06), Vector3(0.105 * side, 0.17, 0.02), 0.012, 0.006, olive, mask)


## Chèche olive à mailles noires noué autour du cou, pan qui tombe sur le
## haut de la poitrine.
func _build_shemagh(kit: Node3D) -> void:
	var scarf := _pivot(kit, Vector3.ZERO, "Shemagh")
	var olive := _recon_olive(0.05)
	var dark := _mat(Color(0.07, 0.08, 0.06), 0.95)
	# Deux tours fins serrés autour du cou (le second, plus bas, à mailles
	# noires), pan mince plaqué sur le haut de la poitrine.
	for k in 2:
		var roll := LowPoly.torus(0.068 + 0.004 * k, 0.08 + 0.004 * k, 14, 5)
		_mesh(scarf, roll, Vector3(0.0, 0.6 - 0.018 * k, 0.004), olive if k == 0 else dark).scale = Vector3(1.05, 0.7, 1.1)
	var drape := _ellipsoid(scarf, 0.065, Vector3(1.0, 0.85, 0.1), Vector3(0.015, 0.54, _chest_front(0.54, 0.0) - 0.002), olive)
	drape.name = "ShemaghDrape"
	drape.rotation.z = 0.12
	for k in 3:
		_box(scarf, Vector3(0.09 - 0.022 * k, 0.003, 0.002), Vector3(0.015, 0.56 - 0.016 * k, _chest_front(0.55, 0.0) - 0.008), dark)


## Harnais de poitrine sans plaques : panneau ventral à quatre chargeurs
## noirs qui dépassent, poche administrative à drapeau suspendue dessous,
## bretelles en H, sangle dorsale. Renvoie le devant du panneau (z).
func _build_recon_rig() -> float:
	var rig := _pivot(_torso, Vector3.ZERO, "Vest")
	var panel := minf(_chest_front(0.34, 0.0), _chest_front(0.26, 0.0)) - 0.018
	var edge := _mat(_gear_tone().darkened(0.35), 0.9)
	_padded(rig, Vector3(0.32, 0.13, 0.034), Vector3(0.0, 0.31, panel), _m_gear).name = "RigPanel"
	var mag := _mat(Color(0.06, 0.06, 0.065), 0.5)
	for i in 4:
		var x := (float(i) - 1.5) * 0.068
		var pouch := _padded(rig, Vector3(0.058, 0.1, 0.04), Vector3(x, 0.3, panel - 0.034), _m_gear)
		pouch.name = "MagPouch"
		_padded(rig, Vector3(0.046, 0.05, 0.026), Vector3(x, 0.37, panel - 0.036), mag).name = "Magazine"
		_padded(rig, Vector3(0.06, 0.006, 0.042), Vector3(x, 0.345, panel - 0.034), edge)
	# Poche administrative suspendue (« hanger ») : rabat, drapeau basse
	# visibilité.
	var hanger := _pivot(rig, Vector3(0.0, 0.2, _chest_front(0.2, 0.0) - 0.026), "HangerPouch")
	_padded(hanger, Vector3(0.24, 0.1, 0.045), Vector3.ZERO, _m_gear)
	_padded(hanger, Vector3(0.245, 0.03, 0.05), Vector3(0.0, 0.04, 0.0), edge)
	var flag := _mat(Color(0.32, 0.37, 0.27), 0.85)
	_padded(hanger, Vector3(0.07, 0.042, 0.006), Vector3(-0.045, -0.01, -0.025), flag).name = "FlagPatch"
	for k in 3:
		_padded(hanger, Vector3(0.04, 0.005, 0.004), Vector3(-0.03, -0.022 + 0.012 * k, -0.029), _mat(Color(0.22, 0.26, 0.19), 0.85))
	# Bretelles en H : du panneau, par-dessus les épaules, croisées dans le
	# dos jusqu'à la ceinture du harnais.
	_limb(rig, BodyMesh.band(_female, 0.255, 0.29, 0.012, _bulk), edge)
	var back := BodyMesh.torso_back(0.42, 0.0, _female, _bulk) + 0.008
	for side: float in [-1.0, 1.0]:
		_strap(Vector3(0.11 * side, 0.36, panel - 0.012), Vector3(0.1 * side, 0.54, _chest_front(0.54, 0.1) - 0.008), 0.04, 0.012, _m_gear, rig)
		_strap(Vector3(0.1 * side, 0.54, _chest_front(0.54, 0.1) - 0.008), Vector3(0.1 * side, 0.6, 0.0), 0.04, 0.012, _m_gear, rig)
		_strap(Vector3(0.1 * side, 0.6, 0.0), Vector3(0.1 * side, 0.52, back), 0.04, 0.012, _m_gear, rig)
		_strap(Vector3(0.1 * side, 0.52, back), Vector3(-0.08 * side, 0.29, back - 0.01), 0.04, 0.012, _m_gear, rig)
	return panel - 0.03


## Ceinturon et poches de la tenue de reconnaissance : chèche, ceinturon
## rembourré, porte-chargeur de pistolet, grande poche de vidage ouverte
## sur la hanche gauche, poche médicale à droite.
func _build_recon_kit(kit: Node3D, edge: StandardMaterial3D) -> void:
	_build_shemagh(kit)
	_limb(kit, BodyMesh.band(_female, 0.04, 0.115, 0.022, _bulk), _m_gear).name = "BattleBelt"
	_limb(kit, BodyMesh.band(_female, 0.07, 0.09, 0.028, _bulk), edge)
	var belt_front := _chest_front(0.08, 0.0) - 0.03
	_padded(kit, Vector3(0.065, 0.045, 0.014), Vector3(0.0, 0.08, belt_front - 0.004), _m_dark).name = "Buckle"
	var pistol_mag := _pivot(kit, Vector3(-0.11, 0.07, _chest_front(0.08, -0.11) - 0.028), "PistolMagPouch")
	pistol_mag.rotation.y = 0.4
	_padded(pistol_mag, Vector3(0.036, 0.085, 0.03), Vector3.ZERO, _m_gear)
	_padded(pistol_mag, Vector3(0.028, 0.022, 0.02), Vector3(0.0, 0.05, 0.002), _m_coyote)
	# Poche de vidage : sac de toile ouvert, qui pend sur la fesse gauche.
	var dump := _pivot(kit, Vector3(-0.18, 0.02, BodyMesh.torso_back(0.08, -0.14, _female, _bulk) - 0.02), "DumpPouch")
	dump.rotation.y = 0.9
	_ellipsoid(dump, 0.075, Vector3(1.1, 1.5, 0.75), Vector3(0.0, -0.06, 0.0), _m_gear)
	var rim := LowPoly.torus(0.06, 0.075, 12, 5)
	_mesh(dump, rim, Vector3(0.0, 0.03, 0.0), edge).scale = Vector3(1.1, 1.0, 0.75)
	var medic := _pivot(kit, Vector3(0.17, 0.06, BodyMesh.torso_back(0.08, 0.14, _female, _bulk) - 0.01), "MedicPouch")
	medic.rotation.y = -0.8
	_padded(medic, Vector3(0.09, 0.1, 0.05), Vector3.ZERO, _m_gear)
	_padded(medic, Vector3(0.03, 0.03, 0.004), Vector3(0.0, 0.01, 0.027), _m_red)


## Texte de la bande nominative (épaule droite, tenue de reconnaissance)
## sans profil, ou d'un profil qui n'en a pas (`OperatorProfile.name_tape`).
const NAME_TAPE := "NEK-666"


## Manche de la tenue de reconnaissance : pas de protège-bras ; panneau à
## scratch sur le haut du bras, bande nominative noire à lettres claires
## `OperatorProfile.name_tape` (bras droit) ou drapeau basse visibilité (bras gauche).
func _build_recon_sleeve(shoulder: Node3D, side: float, arm: float) -> void:
	# Panneau incliné sur la pente du deltoïde.
	var top := _arm_relief(-0.035, arm)
	var bottom := _arm_relief(-0.125, arm)
	var out := 0.059 * arm + maxf(_arm_relief(-0.08, arm), (top + bottom) * 0.5)
	var panel := _pivot(shoulder, Vector3(out * side, -0.08, 0.0), "SleevePatches")
	panel.rotation.z = atan2(top - bottom, 0.09) * side
	_box(panel, Vector3(0.006, 0.1, 0.075), Vector3.ZERO, _mat(_gear_tone().darkened(0.12), 0.9))
	if side > 0.0:
		var tape := _box(panel, Vector3(0.006, 0.032, 0.07), Vector3(0.003 * side, 0.03, 0.0), _mat(Color(0.12, 0.13, 0.1), 0.85))
		tape.name = "NameTape"
		# Lettres brodées en relief, lisibles de l'extérieur du bras (avant
		# du bras à gauche du lecteur).
		var text := TextMesh.new()
		text.text = outfit.name_tape if outfit and not outfit.name_tape.is_empty() else NAME_TAPE
		text.font_size = 24
		text.pixel_size = 0.0005
		text.depth = 0.001
		var letters := _mesh(panel, text, Vector3(0.0065 * side, 0.03, 0.0), _mat(Color(0.72, 0.72, 0.64), 0.8))
		letters.name = "NameTapeText"
		letters.rotation.y = PI / 2.0
	else:
		var flag := _mat(Color(0.32, 0.37, 0.27), 0.85)
		_box(panel, Vector3(0.006, 0.034, 0.055), Vector3(0.003 * side, 0.025, 0.0), flag)
		for k in 3:
			_box(panel, Vector3(0.007, 0.004, 0.034), Vector3(0.004 * side, 0.015 + 0.008 * k, 0.01), _mat(Color(0.22, 0.26, 0.19), 0.85))


## Sac d'assaut de la tenue de reconnaissance : corps galbé, poche avant à
## panneau de scratch olive, poches latérales, rangées de sangles, poignée.
func _build_recon_pack(back: float) -> void:
	var pack := _pivot(_torso, Vector3.ZERO, "Backpack")
	var edge := _mat(_gear_tone().darkened(0.35), 0.9)
	_padded(pack, Vector3(0.3, 0.4, 0.15), Vector3(0.0, 0.35, back + 0.07), _m_gear).name = "PackBody"
	_ellipsoid(pack, 0.15, Vector3(1.0, 0.35, 0.5), Vector3(0.0, 0.55, back + 0.07), _m_gear)
	_padded(pack, Vector3(0.24, 0.2, 0.05), Vector3(0.0, 0.3, back + 0.17), _m_gear).name = "FrontPocket"
	_padded(pack, Vector3(0.11, 0.07, 0.006), Vector3(0.0, 0.47, back + 0.148), _recon_olive()).name = "VelcroPatch"
	for side: float in [-1.0, 1.0]:
		_padded(pack, Vector3(0.045, 0.16, 0.09), Vector3(0.17 * side, 0.27, back + 0.07), _m_gear)
	for k in 3:
		_padded(pack, Vector3(0.25, 0.008, 0.004), Vector3(0.0, 0.22 + 0.04 * k, back + 0.197), edge)
	_padded(pack, Vector3(0.08, 0.02, 0.025), Vector3(0.0, 0.58, back + 0.03), edge).name = "PackHandle"


## Protège-bras de la tenue Multicam : coque rembourrée sur le deltoïde et
## le haut du bras, panneau à scratch et ses écussons (bras gauche :
## drapeau basse visibilité, bandeau d'unité, écusson rond noir ; bras
## droit : bandeau jaune et noir, écusson rond rouge et jaune), écusson
## d'équipe au-dessus.
func _build_mc_arm_guard(shoulder: Node3D, side: float, arm: float) -> void:
	var guard := _ellipsoid(shoulder, 0.06 * arm, Vector3(1.0, 1.75, 1.08), Vector3((0.008 + _arm_relief(-0.06, arm)) * side, -0.1, 0.0), _m_gear)
	guard.name = "ArmGuard"
	var cuff := _tapered(shoulder, 0.06 * arm, 0.058 * arm, 0.02, Vector3(0.006 * side, -0.205, 0.0), _mat(_gear_tone().darkened(0.35), 0.9))
	cuff.name = "ArmGuardStrap"
	# Posés sur le protège-bras, décalé comme lui.
	var out := 0.063 * arm + _arm_relief(-0.06, arm)
	var panel := _pivot(shoulder, Vector3(out * side, -0.105, 0.0), "ArmPatches")
	_box(panel, Vector3(0.008, 0.12, 0.08), Vector3.ZERO, _mat(_gear_tone().darkened(0.12), 0.9))
	_box(panel, Vector3(0.006, 0.026, 0.05), Vector3(0.004 * side, 0.072, 0.0), _m_team)
	if side < 0.0:
		var flag := _mat(Color(0.32, 0.37, 0.27), 0.85)
		_box(panel, Vector3(0.006, 0.034, 0.055), Vector3(0.004 * side, 0.036, 0.0), flag)
		for k in 3:
			_box(panel, Vector3(0.007, 0.004, 0.034), Vector3(0.005 * side, 0.026 + 0.008 * k, 0.01), _mat(Color(0.22, 0.26, 0.19), 0.85))
		_box(panel, Vector3(0.006, 0.024, 0.06), Vector3(0.004 * side, -0.006, 0.0), _mat(Color(0.62, 0.56, 0.42), 0.8))
		_box(panel, Vector3(0.007, 0.01, 0.04), Vector3(0.005 * side, -0.006, 0.0), _mat(Color(0.25, 0.22, 0.16), 0.8))
		var round := _cylinder(panel, 0.022, 0.006, Vector3(0.004 * side, -0.042, 0.0), _m_dark)
		round.rotation.z = PI / 2.0
		var mark := _cylinder(panel, 0.012, 0.007, Vector3(0.005 * side, -0.042, 0.0), _m_white)
		mark.rotation.z = PI / 2.0
	else:
		_box(panel, Vector3(0.006, 0.028, 0.06), Vector3(0.004 * side, 0.03, 0.0), _mat(Color(0.86, 0.66, 0.1), 0.7))
		_box(panel, Vector3(0.007, 0.012, 0.03), Vector3(0.005 * side, 0.03, 0.0), _m_dark)
		var round := _cylinder(panel, 0.022, 0.006, Vector3(0.004 * side, -0.014, 0.0), _mat(Color(0.85, 0.62, 0.1), 0.7))
		round.rotation.z = PI / 2.0
		var mark := _cylinder(panel, 0.013, 0.007, Vector3(0.005 * side, -0.014, 0.0), _m_red)
		mark.rotation.z = PI / 2.0


## Avant-bras de la tenue Multicam : manche serrée au poignet (patte à
## scratch) et montre noire au poignet gauche.
func _build_mc_forearm(elbow: Node3D, side: float, arm: float) -> void:
	_tapered(elbow, 0.041 * arm, 0.041 * arm, 0.026, Vector3(0.0, -FOREARM_LENGTH + 0.07, 0.0), _m_top).name = "Cuff"
	_box(elbow, Vector3(0.012, 0.024, 0.03), Vector3(0.04 * side * arm, -FOREARM_LENGTH + 0.07, 0.0), _m_top)
	if side < 0.0:
		var watch := _tapered(elbow, 0.04 * arm, 0.04 * arm, 0.018, Vector3(0.0, -FOREARM_LENGTH + 0.045, 0.0), _m_dark)
		watch.name = "Watch"
		var dial := _cylinder(elbow, 0.017, 0.012, Vector3(0.042 * side * arm, -FOREARM_LENGTH + 0.045, 0.0), _m_dark)
		dial.rotation.z = PI / 2.0
		var glass := _cylinder(elbow, 0.012, 0.013, Vector3(0.043 * side * arm, -FOREARM_LENGTH + 0.045, 0.0), _m_weapon)
		glass.rotation.z = PI / 2.0


## Écussons du casque Multicam : drapeau basse visibilité sur le côté
## gauche, groupe sanguin sur le côté droit, balise infrarouge au sommet.
func _build_mc_helmet_patches() -> void:
	var flag := _mat(Color(0.32, 0.37, 0.27), 0.85)
	_shell_box(Vector3(0.05, 0.005, 0.035), 0.72, -1.25, 0.003, flag, false)
	_shell_box(Vector3(0.045, 0.005, 0.03), 0.72, 1.25, 0.003, _mat(Color(0.25, 0.3, 0.2), 0.85), false)
	_shell_box(Vector3(0.018, 0.006, 0.012), 0.72, 1.25, 0.007, _mat(Color(0.62, 0.6, 0.45), 0.8), false)
	_shell_box(Vector3(0.022, 0.018, 0.03), 0.25, PI, 0.004, _m_dark)


func _build_sunglasses() -> void:
	var glasses := _pivot(_head, Vector3.ZERO, "Sunglasses")
	var lens := _mat(Color(0.06, 0.05, 0.04), 0.08, 0.9)
	lens.emission_enabled = true
	lens.emission = Color(0.45, 0.22, 0.05)
	lens.emission_energy_multiplier = 0.15
	if _multicam:
		# Lunettes balistiques enveloppantes, verres rouge orangé miroités.
		lens = _mat(Color(0.62, 0.1, 0.06), 0.06, 0.7)
		lens.emission_enabled = true
		lens.emission = Color(0.7, 0.12, 0.05)
		lens.emission_energy_multiplier = 0.35
	var frame := _mat(Color(0.04, 0.04, 0.045), 0.6)
	var wrap := 1.18 if _multicam else 1.0
	for side: float in [-1.0, 1.0]:
		var piece := _ellipsoid(glasses, 0.024 * wrap, Vector3(1.25, 0.62, 0.4), Vector3(0.036 * side * wrap, 0.191, -0.104), lens)
		piece.rotation.y = 0.28 * side
		_strap(Vector3(0.062 * side, 0.2, -0.094), Vector3(0.079 * side, 0.197, 0.0), 0.006, 0.012, frame, glasses)
	_box(glasses, Vector3(0.11, 0.007, 0.01), Vector3(0.0, 0.2, -0.109), frame)
	_box(glasses, Vector3(0.014, 0.01, 0.008), Vector3(0.0, 0.194, -0.112), frame)


## Uniforme de ce soldat ennemi, pour un déguisement
## (`Commando.wear_disguise`) : couleurs de la tenue, du harnais et du
## couvre-chef.
func guard_uniform() -> Dictionary:
	var look := _guard_look if not _guard_look.is_empty() else _pick_guard_look()
	var headwear: StringName = look.get("headwear", &"helmet")
	return {
		"uniform": uniform_color, "gear": gear_color, "headwear": headwear,
		"headwear_color": (uniform_color as Color).darkened(0.1) if headwear == &"helmet" else look.get("headwear_color", helmet_color),
	}


## Uniforme pris (`Enemy.strip_uniform`) : maillot et pantalon clairs, sans
## harnais.
func strip_uniform() -> void:
	uniform_color = Color(0.78, 0.76, 0.7)
	gear_color = Color(0.7, 0.68, 0.62)
	_rebuild()


## Apparence d'un soldat ennemi : visage, cheveux, barbe et couvre-chef,
## toujours la même pour un même nœud.
func _pick_guard_look() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(get_path())) if is_inside_tree() else 0
	var headwear: StringName = [&"helmet", &"helmet", &"cap", &"beret"][rng.randi() % 4]
	return {
		"skin": rng.randi() % GearCatalog.SKINS.size(),
		"hair_color": rng.randi() % GearCatalog.HAIR_COLORS.size(),
		"hair_style": [&"short", &"short", &"shaved"][rng.randi() % 3],
		"beard": [&"none", &"stubble", &"full"][rng.randi() % 3],
		"headwear": headwear,
		"headwear_color": [Color(0.42, 0.1, 0.1), Color(0.15, 0.15, 0.13), Color(0.3, 0.32, 0.2)][rng.randi() % 3],
		"radio": rng.randf() < 0.4,
		"build": GUARD_BUILD_DRAW[rng.randi() % GUARD_BUILD_DRAW.size()],
	}


## Corpulences des gardes : [corpulence (`BodyMesh`), taille].
const GUARD_BUILDS := {
	&"slim": [0.9, 1.01],
	&"average": [1.0, 1.0],
	&"stocky": [1.1, 0.96],
	&"tall": [0.97, 1.05],
	&"heavy": [1.18, 0.99],
}
## Tirage : la corpulence moyenne revient plus souvent.
const GUARD_BUILD_DRAW: Array[StringName] = [&"slim", &"average", &"average", &"stocky", &"tall", &"heavy"]


## Épaisseur des membres selon la corpulence (moins marquée que le torse).
func _limb_bulk() -> float:
	return lerpf(1.0, _bulk, 0.7)


## Équipement qui distingue la spécialité au premier coup d'œil.
func _build_specialty(front: float, back: float) -> void:
	var specialty := &"none" if outfit == null else outfit.specialty
	if specialty == &"none":
		return
	var gear := _pivot(_torso, Vector3.ZERO, "Specialty")
	match specialty:
		&"marksman":
			# Écharpe de camouflage au cou, télémètre, tapis de tir roulé
			# en travers du haut du dos.
			var scarf := _tapered(gear, 0.088, 0.105, 0.06, Vector3(0.0, 0.565, 0.008), _m_scrim)
			scarf.scale.z = 0.9
			for side: float in [-1.0, 1.0]:
				var tail := _box(gear, Vector3(0.05, 0.16, 0.012), Vector3(0.035 * side, 0.47, back + 0.005), _m_scrim)
				tail.rotation.z = 0.15 * side
			_box(gear, Vector3(0.05, 0.09, 0.04), Vector3(0.11, 0.45, front - 0.02), _m_gear)
			_box(gear, Vector3(0.035, 0.03, 0.05), Vector3(0.11, 0.51, front - 0.02), _m_weapon)
			var mat := _cylinder(gear, 0.055, 0.46, Vector3(0.0, 0.6, back + 0.05), _m_scrim)
			mat.rotation.z = PI / 2.0
			for side: float in [-1.0, 1.0]:
				var band := _cylinder(gear, 0.058, 0.02, Vector3(0.15 * side, 0.6, back + 0.05), _m_weapon)
				band.rotation.z = PI / 2.0
		&"scout":
			# Jumelles sur la poitrine, poche à eau plate dans le dos.
			for side: float in [-1.0, 1.0]:
				var tube := _cylinder(gear, 0.026, 0.1, Vector3(0.032 * side, 0.48, front - 0.04), _m_weapon)
				tube.rotation.x = 0.15
				_cylinder(gear, 0.021, 0.006, Vector3(0.032 * side, 0.428, front - 0.033), _m_lens)
			_box(gear, Vector3(0.03, 0.03, 0.02), Vector3(0.0, 0.5, front - 0.04), _m_weapon)
			if not _wears(&"backpack"):
				_box(gear, Vector3(0.2, 0.3, 0.05), Vector3(0.0, 0.36, back + 0.025), _m_gear)
				var hose := _cylinder(gear, 0.008, 0.3, Vector3(0.1, 0.45, front + 0.07), _m_weapon)
				hose.rotation.x = 0.25
		&"sapper":
			# Pied-de-biche d'effraction en travers du dos, bobine de
			# cordeau détonant sur la hanche.
			var bar := _box(gear, Vector3(0.026, 0.72, 0.026), Vector3(0.0, 0.38, back + (0.12 if _wears(&"backpack") else 0.03)), _m_steel)
			bar.rotation.z = 0.75
			var fork := _box(bar, Vector3(0.07, 0.03, 0.02), Vector3(0.0, 0.37, 0.0), _m_steel)
			fork.rotation.x = 0.4
			var spool := _cylinder(gear, 0.05, 0.05, Vector3(-0.22, 0.02, 0.06), _m_red)
			spool.rotation.z = PI / 2.0
			_cylinder(gear, 0.025, 0.055, Vector3(-0.22, 0.02, 0.06), _m_weapon).rotation.z = PI / 2.0
		&"medic":
			# Grand sac de soins à la hanche droite, croix rouge sur fond blanc.
			var bag := _box(gear, Vector3(0.09, 0.16, 0.2), Vector3(0.23, 0.0, 0.03), _m_gear)
			_box(bag, Vector3(0.004, 0.08, 0.08), Vector3(0.047, 0.0, 0.0), _m_white)
			_box(bag, Vector3(0.006, 0.06, 0.018), Vector3(0.048, 0.0, 0.0), _m_red)
			_box(bag, Vector3(0.006, 0.018, 0.06), Vector3(0.048, 0.0, 0.0), _m_red)


## Gilet des ennemis : panneau ventral de quatre porte-chargeurs ouverts,
## bretelles croisées dans le dos, pas de plaques.
func _build_chest_rig() -> void:
	var rig := _pivot(_torso, Vector3.ZERO, "Vest")
	# Panneau calé sur le ventre, quelle que soit la corpulence.
	var panel := minf(_chest_front(0.3, 0.0), _chest_front(0.24, 0.0)) - 0.016
	_padded(rig, Vector3(0.3, 0.17, 0.03), Vector3(0.0, 0.3, panel), _m_gear)
	for i in 4:
		var x := (float(i) - 1.5) * 0.072
		_padded(rig, Vector3(0.062, 0.12, 0.045), Vector3(x, 0.29, panel - 0.03), _m_gear)
		_padded(rig, Vector3(0.04, 0.05, 0.03), Vector3(x, 0.36, panel - 0.028), _m_weapon)
	_limb(rig, BodyMesh.band(_female, 0.215, 0.265, 0.012, _bulk), _m_gear)
	var back := BodyMesh.torso_back(0.4, 0.0, _female, _bulk) + 0.006
	for side: float in [-1.0, 1.0]:
		_padded(rig, Vector3(0.05, 0.02, 0.28), Vector3(0.1 * side, 0.556, 0.0), _m_gear)
		_strap(Vector3(0.12 * side, 0.54, back), Vector3(-0.12 * side, 0.26, back - 0.01), 0.045, 0.012, _m_gear, rig)
		_strap(Vector3(0.1 * side, 0.54, _chest_front(0.54, 0.1) - 0.006), Vector3(0.11 * side, 0.36, panel - 0.015), 0.045, 0.012, _m_gear, rig)


## Équipement visible : grenades et charges au ceinturon, trousse de soins
## dans le dos, fourreaux des couteaux de lancer sur la poitrine (`front` :
## devant du buste).
func _build_equipment(front: float) -> void:
	if outfit == null:
		return
	var grenade_spots: Array[Vector3] = [Vector3(0.17, 0.03, -0.1), Vector3(-0.165, 0.03, -0.1), Vector3(0.21, 0.03, 0.0), Vector3(-0.2, 0.03, 0.08)]
	for i in outfit.grenades:
		var grenade := _pivot(_torso, grenade_spots[i], "Grenade%d" % (i + 1))
		_sphere(grenade, 0.034, Vector3.ZERO, _m_grenade)
		_box(grenade, Vector3(0.012, 0.035, 0.014), Vector3(0.0, 0.035, -0.02), _m_steel)
	for i in outfit.explosives:
		var charge := _box(_torso, Vector3(0.09, 0.06, 0.045), Vector3(0.125 * (1.0 if i == 0 else -1.0), 0.05, 0.14), _m_explosive)
		charge.name = "Explosive%d" % (i + 1)
		_box(charge, Vector3(0.012, 0.012, 0.05), Vector3(0.025, 0.035, 0.0), _m_red)
	if outfit.medkit > 0:
		var kit := _box(_torso, Vector3(0.08, 0.08, 0.05), Vector3(0.0, 0.05, BodyMesh.torso_back(0.085, 0.0, _female, _bulk) + 0.034), _m_gear)
		kit.name = "Medkit"
		_box(kit, Vector3(0.05, 0.014, 0.004), Vector3(0.0, 0.0, 0.026), _m_red)
		_box(kit, Vector3(0.014, 0.05, 0.004), Vector3(0.0, 0.0, 0.026), _m_red)
	# En tenue civile, les couteaux se portent sous la veste.
	for i in 0 if _civil else outfit.throwing_knives:
		var sheath := _pivot(_torso, Vector3(-0.115 - 0.035 * i, 0.36, front - 0.02), "ThrowingKnife%d" % (i + 1))
		_box(sheath, Vector3(0.026, 0.13, 0.016), Vector3.ZERO, _m_gear)
		_box(sheath, Vector3(0.02, 0.05, 0.014), Vector3(0.0, 0.09, 0.0), _m_weapon)


## Arme secondaire dans son holster, sur la cuisse droite.
func _build_sidearm(leg: Node3D) -> void:
	var kind := &"pistol" if outfit == null else outfit.secondary
	if kind == &"none":
		return
	var holster := _pivot(leg, Vector3.ZERO, "Sidearm")
	if _civil:
		# Tenue civile : arme sous la veste, rien à la cuisse.
		return
	if _sidearm_built:
		# Arme en main : holster vide.
		_part(holster, Vector3(0.05, 0.20, 0.12), Vector3(0.115, -0.20, 0.0), _m_gear)
		return
	if kind == &"machine_pistol":
		_part(holster, Vector3(0.06, 0.24, 0.13), Vector3(0.12, -0.21, 0.0), _m_gear)
		_part(holster, Vector3(0.04, 0.09, 0.13), Vector3(0.125, -0.06, 0.02), _m_weapon)
		_part(holster, Vector3(0.025, 0.07, 0.03), Vector3(0.125, -0.02, 0.05), _m_weapon)
		return
	_part(holster, Vector3(0.05, 0.20, 0.12), Vector3(0.115, -0.20, 0.0), _m_gear)
	_part(holster, Vector3(0.035, 0.07, 0.10), Vector3(0.12, -0.07, 0.02), _m_weapon)


## Vrai si l'opérateur porte l'accessoire `accessory` (toujours, sans profil).
func _wears(accessory: StringName) -> bool:
	if not _guard_look.is_empty():
		return accessory == &"vest" or (accessory == &"radio" and _guard_look["radio"])
	return outfit == null or bool(outfit.get(accessory))


## Tissu de couleur `color`, ou du camouflage `camo` s'il y en a un
## (texture plaquée en triplanaire dans le repère de chaque pièce), avec
## plis et coutures en relief (`fabric_normal_map`).
func _cloth(color: Color, camo: StringName = &"") -> StandardMaterial3D:
	var material := _mat(color, 0.95)
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 2.5
	material.normal_enabled = true
	material.normal_texture = fabric_normal_map()
	material.normal_scale = 0.8
	if not camo.is_empty():
		material.albedo_color = Color.WHITE
		material.albedo_texture = GearCatalog.camo_texture(camo)
		material.uv1_scale = Vector3.ONE * _camo_scale(camo, 2.5)
	return material


## Teinte dominante de la toile du gilet : sa couleur, ou la couleur de
## fond de son camouflage (la texture remplace alors la couleur, blanche).
func _gear_tone() -> Color:
	var camo := outfit.camo_of(&"vest") if outfit else &""
	if camo.is_empty() or not GearCatalog.CAMOS.has(camo):
		return _m_gear.albedo_color
	return GearCatalog.CAMOS[camo]["colors"][0]


## Échelle du motif `camo` sur le tissu : le Multicam, plus fin, est
## plaqué plus grand (taches à l'échelle du corps).
static func _camo_scale(camo: StringName, base: float) -> float:
	if GearCatalog.CAMOS.has(camo) and GearCatalog.CAMOS[camo].get("style", &"") == &"multicam":
		return base * 0.6
	return base


## Toile du gilet et des poches : même relief, plus serré et plus discret.
func _webbing(color: Color, camo: StringName = &"") -> StandardMaterial3D:
	var material := _mat(color, 0.85)
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 6.0
	if not camo.is_empty():
		material.albedo_color = Color.WHITE
		material.albedo_texture = GearCatalog.camo_texture(camo)
		material.uv1_scale = Vector3.ONE * _camo_scale(camo, 3.0)
	material.normal_enabled = true
	material.normal_texture = fabric_normal_map()
	material.normal_scale = 0.35
	return material


const FABRIC_SIZE := 256
## Écart (pixels) entre deux coutures de la texture de tissu.
const FABRIC_SEAM := 128
static var _fabric_cache: Texture2D


## Carte normale répétable du tissu, générée une fois : plis (crêtes d'un
## bruit doux), trame fine et coutures piquées.
static func fabric_normal_map() -> Texture2D:
	if _fabric_cache:
		return _fabric_cache
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.012
	noise.fractal_octaves = 2
	var folds := noise.get_seamless_image(FABRIC_SIZE, FABRIC_SIZE)
	var image := Image.create(FABRIC_SIZE, FABRIC_SIZE, false, Image.FORMAT_RGBA8)
	for y in FABRIC_SIZE:
		for x in FABRIC_SIZE:
			var n := folds.get_pixel(x, y).r
			# Pli : crête étroite là où le bruit passe par sa valeur médiane.
			var height := 0.55 * (1.0 - absf(2.0 * n - 1.0)) ** 3
			height += 0.04 * sin(x * PI * 0.5) * sin(y * PI * 0.5)
			var seam := y % FABRIC_SEAM
			if seam < 3:
				height -= 0.25
			elif seam < 6 and x % 8 < 4:
				height += 0.12
			image.set_pixel(x, y, Color(height, height, height))
	image.bump_map_to_normal_map(6.0)
	image.generate_mipmaps()
	_fabric_cache = ImageTexture.create_from_image(image)
	return _fabric_cache


## Tête : le pivot `_head` (animé) porte le cou ; le crâne et tout ce qu'il
## porte (visage, cheveux, couvre-chef, lunettes) sont regroupés sous
## `_skull`, ramené aux proportions réelles (`SKULL_SCALE`).
func _build_head() -> void:
	_head = _pivot(_torso, Vector3(0.0, 0.57, 0.0), "Head")
	var masked := _wears(&"balaclava")
	# Cou : plus épais chez un homme, incliné vers l'avant de sa base à la
	# tête ; il part sous les trapèzes, remplit le dessous de la mâchoire et
	# rentre haut sous le crâne.
	# Déformé par le squelette : le bas suit le buste, le haut la tête, le
	# milieu un os de cou qui prend la moitié de la rotation de la tête
	# (`_neck_mid`) : le cou se courbe au lieu de pivoter d'un bloc.
	var neck := 0.86 if _female else 1.0
	_neck_mid = _pivot(_torso, _head.position, "NeckMid")
	_skinned(BodyMesh.neck(0.05 * neck, 0.057 * neck, 0.15, Vector3(0.0, 0.04, 0.0), 1.1, -0.03), [_head, _neck_mid, _torso], _head, _m_gear if masked else _m_skin, "Neck")
	_build_head_parts()
	_skull = _pivot(_head, Vector3.ZERO, "Skull")
	_skull.scale = SKULL_SCALE
	for child in _head.get_children():
		if child != _skull:
			child.reparent(_skull, false)


func _build_head_parts() -> void:
	var masked := _wears(&"balaclava")
	_jaw = outfit.jaw if outfit else &"normal"
	_m_face = _face_material()
	if masked:
		# Tête sous cagoule : seuls les yeux et l'arête du nez se voient.
		_head_shape(_recon_olive() if _recon else _m_gear).name = "Balaclava"
		var opening := _ellipsoid(_head, 0.06, Vector3(1.05, 0.36, 0.5), Vector3(0.0, 0.192, -0.078), _m_face)
		opening.name = "EyeOpening"
		_build_eyes()
		if _recon:
			_build_mesh_mask()
	else:
		_build_face()
	if _dress == &"diver":
		_build_dive_mask()
	if outfit and outfit.sunglasses:
		_build_sunglasses()
	if outfit:
		match outfit.headwear:
			&"helmet":
				_build_operator_helmet(outfit.wears_nvg(), outfit.headset)
			&"none":
				if outfit.headset:
					_build_ear_cups()
					_build_headband(HEADBAND_TOPS[&"none"])
			_:
				_build_soft_headwear(outfit.headwear)
				if outfit.headset:
					_build_ear_cups()
					_build_headband(HEADBAND_TOPS.get(outfit.headwear, HEADBAND_TOPS[&"beanie"]))
		return
	if _guard_look.is_empty():
		_build_operator_helmet(true, true)
		return
	match _guard_look["headwear"]:
		&"helmet":
			_build_guard_helmet()
		var kind:
			_build_soft_headwear(kind)


## Casque ancien des soldats ennemis : bombe arrondie sous un couvre-casque
## en toile, bord évasé tout autour, bande élastique et jugulaire.
## Masque de plongée et embout du recycleur, portés dans l'eau seulement.
func _build_dive_mask() -> void:
	var mask := _pivot(_head, Vector3.ZERO, "DiveMask")
	var frame := _mat(Color(0.04, 0.04, 0.045), 0.5)
	var glass := _mat(Color(0.25, 0.42, 0.5), 0.1, 0.6)
	_box(mask, Vector3(0.132, 0.062, 0.03), Vector3(0.0, 0.192, -0.1), frame)
	_box(mask, Vector3(0.116, 0.046, 0.008), Vector3(0.0, 0.192, -0.117), glass).name = "Glass"
	# Sangle autour de la tête, embout devant la bouche.
	for x: float in [-0.07, 0.07]:
		_box(mask, Vector3(0.008, 0.022, 0.13), Vector3(x, 0.195, -0.03), frame)
	_box(mask, Vector3(0.06, 0.035, 0.035), Vector3(0.0, 0.125, -0.1), frame)
	mask.visible = false
	_swim_parts.append(mask)


func _build_guard_helmet() -> void:
	var dome := LowPoly.dome(0.142, 0.142, 14, 4)
	var helmet := _mesh(_head, dome, Vector3(0.0, 0.18, 0.008), _m_helmet)
	helmet.name = "Helmet"
	helmet.scale = Vector3(1.0, 1.02, 1.1)
	var rim := _tapered(_head, 0.142, 0.158, 0.028, Vector3(0.0, 0.17, 0.008), _m_helmet)
	rim.scale.z = 1.1
	var band := _tapered(_head, 0.137, 0.14, 0.02, Vector3(0.0, 0.225, 0.008), _m_dark)
	band.scale.z = 1.1
	for side: float in [-1.0, 1.0]:
		_strap(Vector3(0.135 * side, 0.17, 0.02), Vector3(0.07 * side, 0.06, -0.06), 0.012, 0.004, _m_dark)


## Ellipsoïde à facettes (cheveux) : comme `_ellipsoid`, ombrage plat.
func _facet_ellipsoid(parent: Node3D, radius: float, proportions: Vector3, at: Vector3, material: Material, segments: int = 8, rings: int = 5) -> MeshInstance3D:
	var piece := _mesh(parent, _facet_ball(segments, rings), at, material)
	piece.scale = proportions * radius
	return piece


## `node` et ses descendants ne projettent plus d'ombre.
func _no_cast_shadow(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_no_cast_shadow(child)


## Oreille low poly à facettes : pavillon d'un seul tenant, ourlet (hélix)
## en relief, conque creusée, lobe ; tournée un peu vers l'avant et décollée
## en arrière.
func _build_ear(side: float) -> void:
	var ear := _pivot(_head, Vector3(0.101 * side, 0.18, 0.016), "Ear")
	ear.rotation = Vector3(-0.12, 0.3 * side, -0.12 * side)
	_mesh(ear, _ear_mesh(side), Vector3.ZERO, _m_face).name = "Pinna"


## Contour du pavillon (y, z ; -z vers le visage), de l'attache avant-haut,
## par le haut et l'arrière, jusqu'au lobe et au tragus.
const EAR_OUTLINE: Array[Vector2] = [
	Vector2(0.012, -0.009), Vector2(0.024, -0.005), Vector2(0.029, 0.004),
	Vector2(0.027, 0.013), Vector2(0.018, 0.019), Vector2(0.005, 0.02),
	Vector2(-0.008, 0.017), Vector2(-0.018, 0.011), Vector2(-0.025, 0.004),
	Vector2(-0.026, -0.003), Vector2(-0.02, -0.007), Vector2(-0.009, -0.009),
	Vector2(0.001, -0.011),
]
static var _ear_cache: Dictionary = {}


## Pavillon à facettes. Anneaux : ourlet (dessus), tranche, dos (collé à la
## tête) ; dedans, sillon, crête de l'anthélix, bord de la conque puis son
## fond. L'ourlet se décolle
## vers l'arrière et le haut, reste plaqué à l'avant.
static func _ear_mesh(side: float) -> ArrayMesh:
	if _ear_cache.has(side):
		return _ear_cache[side]
	var count := EAR_OUTLINE.size()
	var rim: Array[Vector3] = []
	var edge: Array[Vector3] = []
	var back: Array[Vector3] = []
	var groove: Array[Vector3] = []
	var ridge: Array[Vector3] = []
	var inner: Array[Vector3] = []
	var center := Vector2(0.001, 0.004)
	# Conque : devant et en bas du pavillon, vers le conduit.
	var bowl := Vector2(-0.004, -0.002)
	for i in count:
		var o: Vector2 = EAR_OUTLINE[i]
		# Décollement : nul à l'attache avant, maximal en haut et derrière.
		var flare := clampf((o.y + 0.012) / 0.03, 0.0, 1.0) * 0.6 + clampf(o.x / 0.03, 0.0, 1.0) * 0.4
		var lift := 0.0015 + 0.0065 * flare
		rim.append(Vector3(lift, o.x, o.y))
		var out := center + (o - center) * 1.08
		edge.append(Vector3(lift - 0.0035, out.x, out.y))
		var rear := center + (o - center) * 0.92
		back.append(Vector3(-0.004, rear.x, rear.y))
		# Sillon derrière l'ourlet, crête de l'anthélix, bord de la conque.
		var dip := center + (o - center) * 0.8
		groove.append(Vector3(lift - 0.0035, dip.x, dip.y))
		var crest := center.lerp(bowl, 0.3) + (o - center) * 0.58
		ridge.append(Vector3(lift * 0.6, crest.x, crest.y))
		var cup := bowl + (o - center) * 0.34
		inner.append(Vector3(-0.001, cup.x, cup.y))
	var hollow := Vector3(-0.0035, bowl.x, bowl.y)
	var rear_center := Vector3(-0.009, center.x, center.y)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	var mirror := Vector3(side, 1.0, 1.0)
	var faces: Array = []
	for i in count:
		var j := (i + 1) % count
		# Dessus de l'ourlet, tranche, dos : vers l'extérieur ; conque : vers
		# le dehors de l'oreille.
		faces.append([rim[i], rim[j], edge[j], edge[i], Vector3.ZERO])
		faces.append([edge[i], edge[j], back[j], back[i], Vector3.ZERO])
		faces.append([groove[i], groove[j], rim[j], rim[i], Vector3(1.0, 0.0, 0.0)])
		faces.append([ridge[i], ridge[j], groove[j], groove[i], Vector3(1.0, 0.0, 0.0)])
		faces.append([inner[i], inner[j], ridge[j], ridge[i], Vector3(1.0, 0.0, 0.0)])
		faces.append([hollow, inner[j], inner[i], Vector3(1.0, 0.0, 0.0)])
		faces.append([rear_center, back[i], back[j], Vector3(-1.0, 0.0, 0.0)])
	for face: Array in faces:
		var points: Array[Vector3] = []
		for k in face.size() - 1:
			points.append(face[k] * mirror)
		var facing: Vector3 = face[face.size() - 1]
		var centroid := Vector3.ZERO
		for q in points:
			centroid += q
		centroid /= points.size()
		if facing == Vector3.ZERO:
			# Tranche et dessus de l'ourlet : vers l'extérieur du contour.
			facing = Vector3(0.3, centroid.y - center.x, centroid.z - center.y)
		facing *= mirror
		var tris: Array = [[points[0], points[1], points[2]]]
		if points.size() == 4:
			tris.append([points[0], points[2], points[3]])
		for t: Array in tris:
			var a: Vector3 = t[0]
			var b: Vector3 = t[1]
			var c: Vector3 = t[2]
			# Faces avant dans le sens horaire : (b - a) × (c - a) vers
			# l'intérieur.
			if (b - a).cross(c - a).dot(facing) > 0.0:
				var swap := b
				b = c
				c = swap
			tool.add_vertex(a)
			tool.add_vertex(b)
			tool.add_vertex(c)
	tool.generate_normals()
	_ear_cache[side] = tool.commit()
	return _ear_cache[side]


## Boule à facettes de rayon 1 (yeux, paupières), ombrage plat.
static var _ball_cache: Dictionary = {}


static func _facet_ball(segments: int, rings: int) -> ArrayMesh:
	var key := Vector2i(segments, rings)
	if _ball_cache.has(key):
		return _ball_cache[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	var point := func(i: int, j: int) -> Vector3:
		var phi := PI * i / rings
		var theta := TAU * j / segments
		return Vector3(sin(phi) * sin(theta), cos(phi), sin(phi) * cos(theta))
	for i in rings:
		for j in segments:
			var quad: Array[Vector3] = [point.call(i, j), point.call(i, j + 1), point.call(i + 1, j + 1), point.call(i + 1, j)]
			for t: Array in [[quad[0], quad[1], quad[2]], [quad[0], quad[2], quad[3]]]:
				var a: Vector3 = t[0]
				var b: Vector3 = t[1]
				var c: Vector3 = t[2]
				if (b - a).cross(c - a).length_squared() < 1e-10:
					continue
				if (b - a).cross(c - a).dot(a + b + c) > 0.0:
					var swap := b
					b = c
					c = swap
				tool.add_vertex(a)
				tool.add_vertex(b)
				tool.add_vertex(c)
	tool.generate_normals()
	_ball_cache[key] = tool.commit()
	return _ball_cache[key]


## Visage découvert : tête, yeux, sourcils, nez, cheveux et barbe d'`outfit`.
func _build_face() -> void:
	var before := _head.get_children()
	_head_shape(_m_face).name = "Face"
	for side: float in [-1.0, 1.0]:
		_build_ear(side)
	_build_eyes()
	_build_marks()
	var nose := MeshInstance3D.new()
	nose.name = "Nose"
	nose.mesh = _nose_mesh(_female, outfit.nose if outfit else &"straight", _jaw)
	nose.material_override = _m_face
	_head.add_child(nose)
	var beard: StringName = _guard_look.get("beard", &"none") if outfit == null else outfit.beard
	if _female:
		beard = &"none"
	# Lèvres posées sur la peau, ou sur la barbe qui la recouvre (même écart
	# sur toute leur largeur) ; elles épousent la courbure du visage.
	var skin_depth := face_depth(0.0, MOUTH_HEIGHT, _female, _jaw)
	var lips_depth := skin_depth
	match beard:
		&"stubble", &"full":
			lips_depth = _beard_point(MOUTH_HEIGHT, 0.0, beard == &"full", jaw_squeeze(false, _jaw)).z
	_mouth = _pivot(_head, Vector3(0.0, MOUTH_HEIGHT, lips_depth), "Mouth")
	_mouth_rest_y = MOUTH_HEIGHT
	var rise := lips_depth - skin_depth
	# Intérieur sombre et dents du haut : cachés derrière les lèvres, ils
	# apparaissent quand la lèvre inférieure descend (douleur, cri).
	_mouth_inner = _mesh(_mouth, _mouth_inside_mesh(_female, _jaw, rise), Vector3.ZERO, _m_dark)
	_mouth_inner.name = "MouthInner"
	_mouth_inner.visible = false
	_mouth_inner_z = 0.0
	_teeth = _box(_mouth, Vector3(0.026 if _female else 0.028, 0.004, 0.0008), Vector3(0.0, -0.0022, -0.0012), _mat(Color(0.86, 0.83, 0.75), 0.4))
	_teeth.name = "Teeth"
	_teeth.visible = false
	_upper_lip = _mesh(_mouth, _lip_mesh(_female, _jaw, rise, true), Vector3.ZERO, _m_lip)
	_upper_lip.name = "UpperLip"
	_lower_lip = _mesh(_mouth, _lip_mesh(_female, _jaw, rise, false), Vector3.ZERO, _m_lip)
	_lower_lip.name = "LowerLip"
	# Petits détails du visage (oreilles, yeux, paupières, cils, sourcils,
	# nez, bouche, marques) : sans ombre portée. À la distance du jeu, la
	# carte d'ombres ne résout pas leurs ombres de quelques millimètres sur la
	# peau, qui scintillaient au moindre mouvement de la tête.
	for child in _head.get_children():
		if child in before or child.name == &"Face":
			continue
		_no_cast_shadow(child)
	var style: StringName = _guard_look.get("hair_style", &"short") if outfit == null else outfit.hair_style
	# Sous un couvre-chef, seuls l'arrière du crâne et la queue de cheval
	# dépassent.
	var covered := (outfit != null and outfit.headwear != &"none") or not _guard_look.is_empty()
	# Chevelure : couche qui épouse le crâne au-dessus de la ligne
	# d'implantation (front, tempes, oreilles, nuque).
	# Sous un couvre-chef, elle reste plaquée (elle ne le traverse pas).
	if style == &"military":
		# Coupe militaire : tondu ras partout (duvet couleur cheveux sur la
		# peau), une bande plus longue sur le dessus, à l'iroquoise.
		var buzz := _mesh(_head, _hair_mesh(_female, _jaw, 0.0038), Vector3.ZERO, _m_buzz)
		buzz.name = "Hair"
		if not covered:
			# Bande du dessus, du front à l'arrière du crâne.
			_mesh(_head, _hair_mesh(_female, _jaw, 0.0075, 0.3), Vector3.ZERO, _m_hair).name = "HairTop"
	elif style != &"shaved":
		var thickness: float = HAIR_THICKNESS.get(style, 0.007)
		if covered:
			thickness = minf(thickness, 0.003)
		var hair := _mesh(_head, _hair_mesh(_female, _jaw, thickness), Vector3.ZERO, _m_hair)
		hair.name = "Hair"
	match style:
		&"ponytail":
			_build_ponytail(covered)
		&"bun":
			_build_bun(covered)
		&"long":
			_build_long_hair(covered)
	match beard:
		&"stubble":
			var stubble := _mesh(_head, _beard_mesh(false, _jaw), Vector3.ZERO, _m_stubble)
			stubble.name = "Beard"
			# Couche collée à la peau : sans ombre portée (scintillement).
			_no_cast_shadow(stubble)
		&"full":
			var beard_mesh := _mesh(_head, _beard_mesh(true, _jaw), Vector3.ZERO, _m_hair)
			beard_mesh.name = "Beard"
			_no_cast_shadow(beard_mesh)
			# Moustache, entre le nez et la lèvre.
			var moustache := _mesh(_head, _moustache_mesh(_jaw, true), Vector3.ZERO, _m_hair)
			moustache.name = "Moustache"
			_no_cast_shadow(moustache)


## Matériau du visage : la peau, ou la peau couverte de peinture de
## camouflage (`face_paint` « full » : motif woodland plaqué).
func _face_material() -> StandardMaterial3D:
	var paint: StringName = outfit.face_paint if outfit else &"none"
	if paint != &"full":
		return _m_skin
	var painted := _m_skin.duplicate() as StandardMaterial3D
	painted.albedo_color = Color(0.85, 0.85, 0.8)
	painted.albedo_texture = GearCatalog.camo_texture(&"woodland")
	painted.uv1_triplanar = true
	painted.uv1_scale = Vector3.ONE * 6.0
	painted.roughness = 0.7
	return painted


## Cicatrice (`scar`) et bandes de peinture (`face_paint` « stripes »),
## posées à la surface du visage.
func _build_marks() -> void:
	if outfit == null:
		return
	var scar_skin := _mat((_m_skin.albedo_color as Color).lightened(0.2).lerp(Color(0.75, 0.45, 0.45), 0.35), 0.5)
	match outfit.scar:
		&"cheek":
			_face_mark(Vector3(-0.052, 0.15, 0.0), Vector3(0.006, 0.05, 0.004), -0.5, scar_skin)
		&"brow":
			_face_mark(Vector3(0.042, 0.21, 0.0), Vector3(0.005, 0.04, 0.004), 0.15, scar_skin)
		&"lip":
			_face_mark(Vector3(0.012, MOUTH_HEIGHT + 0.004, 0.0), Vector3(0.004, 0.03, 0.004), 0.1, scar_skin)
	if outfit.face_paint == &"stripes":
		var dark := _mat(Color(0.12, 0.16, 0.08), 0.8)
		var green := _mat(Color(0.27, 0.33, 0.16), 0.8)
		for side: float in [-1.0, 1.0]:
			_face_mark(Vector3(0.05 * side, 0.165, 0.0), Vector3(0.05, 0.011, 0.005), -0.25 * side, dark)
			_face_mark(Vector3(0.048 * side, 0.145, 0.0), Vector3(0.046, 0.009, 0.005), -0.25 * side, green)
		_face_mark(Vector3(0.0, 0.245, 0.0), Vector3(0.08, 0.012, 0.005), 0.0, dark)


## Marque plate (`size`) au point `at` du visage (x, y ; posée sur la
## surface, `face_depth`), tournée de `roll` dans le plan du visage.
func _face_mark(at: Vector3, size: Vector3, roll: float, material: Material) -> void:
	var depth := face_depth(at.x, at.y, _female, _jaw)
	var mark := _box(_head, size, Vector3(at.x, at.y, depth - 0.0015), material)
	mark.name = "FaceMark"
	# Suit la courbure : tournée vers l'extérieur sur les côtés.
	mark.rotation = Vector3(0.0, -atan2(at.x, absf(depth - HEAD_CENTER.z)) , roll)


## Queue de cheval : attache haute à l'arrière du crâne (plus basse sous un
## couvre-chef, pour sortir sous le bord), élastique, puis une queue à
## facettes qui s'écarte de la nuque, s'épaissit, retombe dans le dos et
## s'effile en pointe ; une arête sur deux en relief (mèches).
func _build_ponytail(covered: bool) -> void:
	var tail := _pivot(_head, Vector3.ZERO, "Ponytail")
	var top := 0.16 if covered else 0.205
	var tie := _head_point(Vector3(0.0, (top - HEAD_CENTER.y) / HEAD_RADII.y, 1.0).normalized(), _female, jaw_squeeze(_female, _jaw))
	# Au-dessus de l'épaisseur de la chevelure.
	tie.z += 0.014
	var key := "tail/%s/%s" % [snappedf(tie.y, 0.001), snappedf(tie.z, 0.001)]
	var path: Array[Vector3] = []
	var radii: Array[float] = []
	# Chemin (y, z) relatif à l'attache, rayon de la section.
	var stops: Array = [[0.0, -0.012, 0.0], [0.0, -0.007, 0.018], [0.0, 0.002, 0.018], [-0.012, 0.02, 0.025], [-0.045, 0.036, 0.028], [-0.09, 0.043, 0.025], [-0.14, 0.04, 0.019], [-0.185, 0.03, 0.011], [-0.215, 0.022, 0.0]]
	for stop: Array in stops:
		path.append(tie + Vector3(0.0, stop[0], stop[1]))
		radii.append(stop[2])
	_mesh(tail, _tube_mesh(key, path, radii, 8, 0.25), Vector3.ZERO, _m_hair).name = "Tail"
	var band_path: Array[Vector3] = [tie + Vector3(0.0, 0.0, -0.007), tie + Vector3(0.0, 0.0, 0.002)]
	var band := _mesh(tail, _tube_mesh(key + "/band", band_path, [0.0215, 0.0215] as Array[float], 8, 0.0), Vector3.ZERO, _m_gear)
	band.name = "Elastic"


## Chignon : mèche enroulée en spirale sur elle-même, en dôme, sur une
## base tenue par un élastique. Plus bas sous un couvre-chef, pour dépasser
## sous le bord.
func _build_bun(covered: bool) -> void:
	var bun := _pivot(_head, Vector3(0.0, 0.15, 0.118) if covered else Vector3(0.0, 0.232, 0.108), "Bun")
	bun.rotation.x = 0.45 if covered else -0.55
	bun.scale = Vector3.ONE * 1.18
	# Base : disque à facettes contre le crâne.
	_facet_ellipsoid(bun, 0.036, Vector3(1.0, 0.95, 0.6), Vector3(0.0, 0.0, 0.014), _m_hair, 9, 4)
	# Torsade : spirale de l'extérieur vers le sommet du dôme.
	var path: Array[Vector3] = []
	var radii: Array[float] = []
	const STEPS := 30
	for k in STEPS + 1:
		var f := float(k) / STEPS
		var a := f * TAU * 2.2
		var r := lerpf(0.03, 0.004, f)
		path.append(Vector3(cos(a) * r, sin(a) * r * 0.92, 0.02 + 0.03 * sin(f * PI * 0.5)))
		radii.append(lerpf(0.0115, 0.0085, f) * (1.0 if k < STEPS else 0.6))
	_mesh(bun, _tube_mesh("bun", path, radii, 6, 0.15), Vector3.ZERO, _m_hair).name = "Coil"
	var band_path: Array[Vector3] = [Vector3(0.0, 0.0, -0.002), Vector3(0.0, 0.0, 0.01)]
	_mesh(bun, _tube_mesh("bun/band", band_path, [0.031, 0.031] as Array[float], 10, 0.0), Vector3.ZERO, _m_gear).name = "Elastic"


static var _tube_cache: Dictionary = {}


## Tube à facettes le long de `path` (rayon `radii` à chaque point, `sides`
## côtés), fermé aux deux bouts (rayon nul : pointe). `ridges` : une arête
## sur deux écartée de cette part du rayon (mèches). Repère transporté le
## long du chemin (pas de torsion). Mis en cache sous `key`.
static func _tube_mesh(key: String, path: Array[Vector3], radii: Array[float], sides: int, ridges: float) -> ArrayMesh:
	if _tube_cache.has(key):
		return _tube_cache[key]
	var count := path.size()
	var tangents: Array[Vector3] = []
	for i in count:
		var t := path[mini(i + 1, count - 1)] - path[maxi(i - 1, 0)]
		tangents.append(t.normalized())
	var side := tangents[0].cross(Vector3.UP if absf(tangents[0].y) < 0.9 else Vector3.RIGHT).normalized()
	var rings: Array = []
	for i in count:
		if i > 0:
			# Transport parallèle : on retire la composante le long de la tangente.
			side = (side - tangents[i] * side.dot(tangents[i])).normalized()
		var up := tangents[i].cross(side)
		var ring: Array[Vector3] = []
		for k in sides:
			var a := TAU * k / sides
			var r := radii[i] * (1.0 + (ridges if k % 2 == 0 else 0.0))
			ring.append(path[i] + (side * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	var add_tri := func(a: Vector3, b: Vector3, c: Vector3, facing: Vector3) -> void:
		if (b - a).cross(c - a).length_squared() < 1e-14:
			return
		# Faces avant dans le sens horaire, vues du dehors.
		if (b - a).cross(c - a).dot(facing) > 0.0:
			var swap := b
			b = c
			c = swap
		tool.add_vertex(a)
		tool.add_vertex(b)
		tool.add_vertex(c)
	for i in count - 1:
		var a_ring: Array = rings[i]
		var b_ring: Array = rings[i + 1]
		var center := (path[i] + path[i + 1]) * 0.5
		for k in sides:
			var n := (k + 1) % sides
			var mid: Vector3 = (a_ring[k] + a_ring[n] + b_ring[k] + b_ring[n]) / 4.0
			add_tri.call(a_ring[k], b_ring[k], b_ring[n], mid - center)
			add_tri.call(a_ring[k], b_ring[n], a_ring[n], mid - center)
	for end: int in [0, count - 1]:
		var ring: Array = rings[end]
		var facing := -tangents[0] if end == 0 else tangents[end]
		for k in sides:
			add_tri.call(path[end], ring[k], ring[(k + 1) % sides], facing)
	tool.generate_normals()
	_tube_cache[key] = tool.commit()
	return _tube_cache[key]


## Cheveux longs : rideau à facettes qui épouse l'arrière du crâne puis
## tombe droit jusqu'aux épaules, pointes de mèches en bas ; deux mèches qui
## encadrent le visage et, tête nue, une frange de côté. Sous un casque, le
## rideau part sous son bord.
func _build_long_hair(covered: bool) -> void:
	var root := _pivot(_head, Vector3.ZERO, "LongHair")
	_mesh(root, _long_hair_mesh(_female, _jaw, covered), Vector3.ZERO, _m_hair).name = "HairCurtain"
	# Mèches qui encadrent le visage, devant les oreilles.
	for side: float in [-1.0, 1.0]:
		var frame := _facet_ellipsoid(root, 0.03, Vector3(0.62, 3.1, 0.9), Vector3(0.09 * side, 0.125, -0.012), _m_hair, 6, 5)
		frame.rotation = Vector3(0.05, 0.0, 0.05 * side)
	if not covered:
		_mesh(root, _fringe_mesh(_female, _jaw), Vector3.ZERO, _m_hair).name = "Fringe"


static var _fringe_cache: Dictionary = {}


## Frange de côté : mèches en lames qui partent du dessus de la chevelure,
## passent la ligne d'implantation et retombent sur le front en balayant
## vers la gauche du personnage (+x), plus longues de ce côté, pointues.
## Chaque mèche est une coque fermée mince, arête au milieu.
static func _fringe_mesh(female: bool, jaw_shape: StringName) -> ArrayMesh:
	var key := "%s/%s" % [female, jaw_shape]
	if _fringe_cache.has(key):
		return _fringe_cache[key]
	var jaw := jaw_squeeze(female, jaw_shape)
	const LOCKS := 7
	const THICK := 0.0028
	var steps: Array[float] = [0.0, 0.3, 0.6, 0.85, 1.0]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	var add_tri := func(a: Vector3, b: Vector3, c: Vector3, facing: Vector3) -> void:
		if (b - a).cross(c - a).length_squared() < 1e-14:
			return
		# Faces avant dans le sens horaire, vues du dehors.
		if (b - a).cross(c - a).dot(facing) > 0.0:
			var swap := b
			b = c
			c = swap
		tool.add_vertex(a)
		tool.add_vertex(b)
		tool.add_vertex(c)
	for k in LOCKS:
		var u := float(k) / (LOCKS - 1)
		var phi_top := lerpf(-0.62, 0.42, u)
		var sweep := lerpf(0.34, 0.46, u)
		var half := 0.12 + 0.025 * sin(u * PI)
		# Pointe : plus basse du côté balayé, sans cacher les sourcils.
		var tip := lerpf(0.5, 0.29, u) + 0.035 * float(k % 2)
		var outer: Array = []
		var inner: Array = []
		var normals: Array = []
		for s in steps:
			var width := 1.0 - pow(s, 1.6)
			var lift := lerpf(0.0165, 0.0035, s) + 0.002 * sin(s * PI)
			var row_out: Array[Vector3] = []
			var row_in: Array[Vector3] = []
			var row_n: Array[Vector3] = []
			for c: float in [-1.0, 0.0, 1.0]:
				var phi := phi_top + sweep * pow(s, 1.2) + c * half * width
				var theta := acos(lerpf(0.8, tip, s))
				var d := Vector3(sin(theta) * sin(phi), cos(theta), -sin(theta) * cos(phi))
				var normal := Vector3(d.x / HEAD_RADII.x, d.y / HEAD_RADII.y, d.z / HEAD_RADII.w).normalized()
				var p := _head_point(d, female, jaw)
				var ridge := 0.0012 if c == 0.0 else 0.0
				row_out.append(p + normal * (lift + ridge))
				row_in.append(p + normal * (lift - THICK))
				row_n.append(normal)
			outer.append(row_out)
			inner.append(row_in)
			normals.append(row_n)
		for i in steps.size() - 1:
			for c in 2:
				var n: Vector3 = normals[i][c] + normals[i][c + 1] + normals[i + 1][c] + normals[i + 1][c + 1]
				for surface: Array in [[outer, n], [inner, -n]]:
					var g: Array = surface[0]
					add_tri.call(g[i][c], g[i + 1][c], g[i + 1][c + 1], surface[1])
					add_tri.call(g[i][c], g[i + 1][c + 1], g[i][c + 1], surface[1])
			# Tranches des deux bords.
			for c: int in [0, 2]:
				var side := (outer[i][c] as Vector3) - (outer[i][1] as Vector3)
				add_tri.call(outer[i][c], outer[i + 1][c], inner[i + 1][c], side)
				add_tri.call(outer[i][c], inner[i + 1][c], inner[i][c], side)
		# Haut de la mèche.
		for c in 2:
			add_tri.call(outer[0][c], outer[0][c + 1], inner[0][c + 1], Vector3.UP)
			add_tri.call(outer[0][c], inner[0][c + 1], inner[0][c], Vector3.UP)
	tool.generate_normals()
	_fringe_cache[key] = tool.commit()
	return _fringe_cache[key]


static var _long_hair_cache: Dictionary = {}


## Rideau des cheveux longs : coque mince (dessus, dessous, tranches) de la
## tempe à l'autre par l'arrière. Il suit le crâne jusqu'à sa partie la plus
## large, puis tombe droit en s'évasant un peu ; plus long au milieu du dos,
## une colonne sur deux en relief et plus longue (pointes).
static func _long_hair_mesh(female: bool, jaw_shape: StringName, covered: bool) -> ArrayMesh:
	var key := "%s/%s/%s" % [female, jaw_shape, covered]
	if _long_hair_cache.has(key):
		return _long_hair_cache[key]
	var jaw := jaw_squeeze(female, jaw_shape)
	const COLUMNS := 18
	const THICK := 0.007
	var start := -0.1 if covered else 0.35
	var surface_rows: Array[float] = [start, lerpf(start, -0.45, 0.5), -0.45]
	var axis := Vector3(HEAD_CENTER.x, 0.0, HEAD_CENTER.z)
	var outer: Array = []
	var inner: Array = []
	for j in COLUMNS + 1:
		var phi := lerpf(PI * 0.52, PI * 1.48, float(j) / COLUMNS)
		var ridge := j % 2 == 0
		var lift := 0.013 + (0.004 if ridge else 0.0)
		var back := (1.0 - cos(phi)) * 0.5
		var bottom := lerpf(-0.01, -0.095, back * back) - (0.014 if ridge else 0.0)
		var out_col: Array[Vector3] = []
		var in_col: Array[Vector3] = []
		var widest := Vector2.ZERO
		var last := Vector3.ZERO
		for unit_y in surface_rows:
			var theta := acos(unit_y)
			var d := Vector3(sin(theta) * sin(phi), cos(theta), -sin(theta) * cos(phi))
			var normal := Vector3(d.x / HEAD_RADII.x, d.y / HEAD_RADII.y, d.z / HEAD_RADII.w).normalized()
			var p := _head_point(d, female, jaw)
			var flat := Vector2(p.x - axis.x, p.z - axis.z)
			# Sous la partie la plus large du crâne, les cheveux ne rentrent
			# plus vers la nuque : ils tombent.
			if flat.length() < widest.length():
				flat = widest
				normal = Vector3(flat.x, 0.0, flat.y).normalized()
			else:
				widest = flat
			var base := Vector3(axis.x + flat.x, p.y, axis.z + flat.y)
			out_col.append(base + normal * lift)
			in_col.append(base + normal * 0.002)
			last = base
		# Chute : droite, un peu évasée vers le bas.
		var radial := Vector3(widest.x, 0.0, widest.y).normalized()
		for f: float in [0.5, 1.0]:
			var y := lerpf(last.y, bottom, f)
			var base := Vector3(axis.x + widest.x, y, axis.z + widest.y) + radial * 0.008 * f
			out_col.append(base + radial * lift)
			in_col.append(base + radial * (lift - THICK))
		outer.append(out_col)
		inner.append(in_col)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	var rows: int = (outer[0] as Array).size()
	var add_quad := func(quad: Array, facing: Vector3) -> void:
		for t: Array in [[quad[0], quad[1], quad[2]], [quad[0], quad[2], quad[3]]]:
			var a: Vector3 = t[0]
			var b: Vector3 = t[1]
			var c: Vector3 = t[2]
			if (b - a).cross(c - a).length_squared() < 1e-14:
				continue
			# Faces avant dans le sens horaire, vues du dehors.
			if (b - a).cross(c - a).dot(facing) > 0.0:
				var swap := b
				b = c
				c = swap
			tool.add_vertex(a)
			tool.add_vertex(b)
			tool.add_vertex(c)
	for j in COLUMNS:
		for i in rows - 1:
			var o: Array = [outer[j][i], outer[j][i + 1], outer[j + 1][i + 1], outer[j + 1][i]]
			var centroid: Vector3 = (o[0] + o[1] + o[2] + o[3]) / 4.0
			var out_dir := Vector3(centroid.x - axis.x, 0.0, centroid.z - axis.z).normalized()
			if i == 0:
				out_dir += Vector3.UP
			add_quad.call(o, out_dir)
			add_quad.call([inner[j][i], inner[j][i + 1], inner[j + 1][i + 1], inner[j + 1][i]], -out_dir)
		# Bas des mèches et haut du rideau.
		add_quad.call([outer[j][rows - 1], inner[j][rows - 1], inner[j + 1][rows - 1], outer[j + 1][rows - 1]], Vector3.DOWN)
		add_quad.call([outer[j][0], inner[j][0], inner[j + 1][0], outer[j + 1][0]], Vector3.UP)
	# Tranches, aux tempes.
	for j: int in [0, COLUMNS]:
		var tangent := Vector3(-1.0 if j == 0 else 1.0, 0.0, 0.0)
		for i in rows - 1:
			var quad: Array = [outer[j][i], outer[j][i + 1], inner[j][i + 1], inner[j][i]]
			var centroid: Vector3 = (quad[0] + quad[1] + quad[2] + quad[3]) / 4.0
			# Vers l'avant et le côté de la tempe.
			var facing := Vector3(0.0, 0.0, -1.0) + tangent * 0.2 * signf(centroid.x)
			add_quad.call(quad, facing)
	tool.generate_normals()
	_long_hair_cache[key] = tool.commit()
	return _long_hair_cache[key]


## Volume de la tête : un seul maillage lissé, crâne arrondi et mâchoire
## plus étroite jusqu'au menton (partagé par tous les modèles).
func _head_shape(material: Material) -> MeshInstance3D:
	var head := MeshInstance3D.new()
	head.mesh = _head_mesh(_female, _jaw)
	head.material_override = material
	_head.add_child(head)
	return head


## Hauteur de la bouche (repère de la tête).
const MOUTH_HEIGHT := 0.119
## Barbe : coque qui épouse la mâchoire, sous le nez, remontant en favoris
## jusqu'aux oreilles ; épaisseur (m) en haut et au menton.
const BEARD_TOP := 0.136
const BEARD_SIDEBURN := 0.04
const BEARD_SPREAD := 1.75
const STUBBLE_THICKNESS := Vector2(0.0035, 0.005)
const FULL_BEARD_THICKNESS := Vector2(0.007, 0.024)

static var _beard_cache: Dictionary = {}


## Barbe fournie à facettes : coque qui épouse la mâchoire (points de
## `_beard_point`), une colonne sur deux en relief vers le bas (mèches),
## bord inférieur en pointes sous le menton et la mâchoire. Grille plus
## lâche que le duvet : l'épaisseur minimale couvre les arêtes de la tête.
static func _full_beard_mesh(jaw: float) -> ArrayMesh:
	const ROWS := 12
	const COLUMNS := 26
	var bottom := HEAD_CENTER.y - HEAD_RADII.z
	var grid: Array = []
	for i in ROWS + 1:
		var f := float(i) / ROWS
		var row: Array[Vector3] = []
		for j in COLUMNS + 1:
			var phi := lerpf(-BEARD_SPREAD, BEARD_SPREAD, float(j) / COLUMNS)
			var top := BEARD_TOP + BEARD_SIDEBURN * absf(sin(phi))
			var point := _beard_point(lerpf(top, bottom, f), phi, true, jaw)
			var axis := Vector3(HEAD_CENTER.x, point.y, HEAD_CENTER.z)
			var out := (point - axis).normalized()
			# Mèches : relief croissant vers le bas, colonnes paires.
			var relief := (0.0035 if j % 2 == 0 else -0.001) * smoothstep(0.3, 1.0, f)
			point += out * (relief + 0.0015)
			if i == ROWS and j % 2 == 0:
				# Pointes : plus bas et un peu en avant.
				point += Vector3(0.0, -0.011, 0.0) + out * 0.004
			row.append(point)
		grid.append(row)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	for i in ROWS:
		for j in COLUMNS:
			var quad: Array = [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
			var center: Vector3 = (quad[0] + quad[1] + quad[2] + quad[3]) / 4.0
			# Bouche dégagée : les lèvres, posées à la surface de la barbe,
			# se voient dans l'ouverture ; la moustache en couvre le haut.
			if center.z < HEAD_CENTER.z and pow(center.x / 0.03, 2.0) + pow((center.y - MOUTH_HEIGHT) / 0.0085, 2.0) < 1.0:
				continue
			var outward := center - Vector3(HEAD_CENTER.x, center.y + 0.03, HEAD_CENTER.z)
			for t: Array in [[quad[0], quad[1], quad[2]], [quad[0], quad[2], quad[3]]]:
				var a: Vector3 = t[0]
				var b: Vector3 = t[1]
				var c: Vector3 = t[2]
				if (b - a).cross(c - a).length_squared() < 1e-14:
					continue
				if (b - a).cross(c - a).dot(outward) > 0.0:
					var swap := b
					b = c
					c = swap
				tool.add_vertex(a)
				tool.add_vertex(b)
				tool.add_vertex(c)
	tool.generate_normals()
	return tool.commit()


## Moustache à facettes : boudin qui suit la lèvre supérieure sous le nez,
## plus épais de part et d'autre du philtrum, pointes tombantes aux coins de
## la bouche ; posée sur la barbe (`full`) ou sur la peau.
static func _moustache_mesh(jaw_shape: StringName, full: bool) -> ArrayMesh:
	var key := "moustache/%s/%s" % [jaw_shape, full]
	var path: Array[Vector3] = []
	var radii: Array[float] = []
	const STEPS := 10
	for k in STEPS + 1:
		var u := lerpf(-1.0, 1.0, float(k) / STEPS)
		var x := u * 0.029
		var y := 0.1325 - 0.012 * pow(absf(u), 2.2)
		var z := face_depth(x, y, false, jaw_shape) - (0.0105 if full else 0.0025)
		path.append(Vector3(x, y, z))
		# Creux au philtrum, plein de chaque côté, pointes fines.
		var r := 0.0048 * sin(PI * (1.0 - absf(u)) * 0.5 + 0.0001) * (0.85 + 0.15 * sin(absf(u) * PI))
		radii.append(0.0 if k == 0 or k == STEPS else r)
	return _tube_mesh(key, path, radii, 6, 0.18)


## Point de la barbe à la hauteur `y` et à l'angle `phi` (0 : devant) autour
## de la tête masculine.
static func _beard_point(y: float, phi: float, full: bool, jaw: float = 0.2) -> Vector3:
	var dy := clampf((y - HEAD_CENTER.y) / HEAD_RADII.z, -1.0, 0.0)
	var ring := sqrt(1.0 - dy * dy)
	var t := -dy
	var skin := Vector3(
		ring * sin(phi) * HEAD_RADII.x * jaw_width(t, jaw, false),
		dy * HEAD_RADII.z,
		-ring * cos(phi) * HEAD_RADII.w * (1.0 - 0.12 * t * t))
	if skin.z < 0.0:
		skin.z *= 1.0 + 0.08 * t
	# Peau de la tête low poly dans la même direction.
	skin = LowPolyHead.point(HEAD_CENTER + skin - LowPolyHead.ORIGIN, false, jaw) - HEAD_CENTER
	var thickness := STUBBLE_THICKNESS if not full else FULL_BEARD_THICKNESS
	var depth := lerpf(thickness.x, thickness.y, smoothstep(0.5, 1.0, t))
	return HEAD_CENTER + skin * (1.0 + depth / maxf(skin.length(), 0.001))


static func _beard_mesh(full: bool, jaw_shape: StringName = &"normal") -> ArrayMesh:
	var variant := "%s/%s" % [full, jaw_shape]
	if _beard_cache.has(variant):
		return _beard_cache[variant]
	var jaw := jaw_squeeze(false, jaw_shape)
	if full:
		_beard_cache[variant] = _full_beard_mesh(jaw)
		return _beard_cache[variant]
	# Barbe de trois jours : grille fine qui suit les facettes de la tête
	# (ombrage plat, comme elle) sans laisser passer la peau entre ses
	# sommets. Grain : teinte tirée au hasard par facette ; densité (alpha)
	# fondue le long de la ligne des joues, aux favoris et sous la mâchoire,
	# plus faible sur le haut des joues qu'autour de la bouche et au menton.
	var rows := 28
	var columns := 48
	var bottom := HEAD_CENTER.y - HEAD_RADII.z
	var points: Array = []
	var alphas: Array = []
	for i in rows + 1:
		var row: Array[Vector3] = []
		var row_alpha: Array[float] = []
		for j in columns + 1:
			var phi := lerpf(-BEARD_SPREAD, BEARD_SPREAD, float(j) / columns)
			var top := BEARD_TOP + BEARD_SIDEBURN * absf(sin(phi))
			var y := lerpf(top, bottom, float(i) / rows)
			row.append(_beard_point(y, phi, false, jaw))
			var alpha := smoothstep(top, top - 0.014, y)
			alpha *= smoothstep(bottom - 0.001, bottom + 0.012, y) * 0.6 + 0.4
			alpha *= 1.0 - smoothstep(BEARD_SPREAD - 0.35, BEARD_SPREAD, absf(phi))
			# Haut des joues plus clairsemé ; bouche et menton plus denses.
			var cheek := smoothstep(0.35, 1.1, absf(phi)) * smoothstep(0.1, 0.135, y)
			alpha *= 1.0 - 0.35 * cheek
			row_alpha.append(alpha * 0.9)
		points.append(row)
		alphas.append(row_alpha)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	for i in rows:
		for j in columns:
			var corners: Array = [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			var center: Vector3 = (points[i][j] + points[i + 1][j + 1]) * 0.5
			var outward := center - Vector3(HEAD_CENTER.x, center.y + 0.03, HEAD_CENTER.z)
			for t: Array in [[corners[0], corners[1], corners[2]], [corners[0], corners[2], corners[3]]]:
				var tone := rng.randf_range(0.78, 1.0)
				var v: Array = []
				for c: Array in t:
					v.append([points[c[0]][c[1]], alphas[c[0]][c[1]]])
				var p0: Vector3 = v[0][0]
				var p1: Vector3 = v[1][0]
				var p2: Vector3 = v[2][0]
				if (p1 - p0).cross(p2 - p0).length_squared() < 1e-16:
					continue
				if (p1 - p0).cross(p2 - p0).dot(outward) > 0.0:
					var swap: Array = v[1]
					v[1] = v[2]
					v[2] = swap
				for entry: Array in v:
					tool.set_color(Color(tone, tone, tone, entry[1]))
					tool.add_vertex(entry[0])
	tool.generate_normals()
	_beard_cache[variant] = tool.commit()
	return _beard_cache[variant]

const HEAD_CENTER := Vector3(0.0, 0.195, 0.008)
## Demi-largeur, demi-hauteurs (au-dessus et au-dessous du centre) et
## demi-profondeur de la tête.
const HEAD_RADII := Vector4(0.0998, 0.1134, 0.141, 0.11)

## Profondeur (z, vers l'avant négatif) de la surface du visage au point
## (`x`, `y`) du repère de la tête : même calcul que `_head_mesh`.
## Resserrement de la mâchoire (0 : aucun) selon la morphologie et la forme
## choisie (`GearCatalog.JAWS`).
static func jaw_squeeze(female: bool, shape: StringName = &"normal") -> float:
	return (0.3 if female else 0.2) + float(GearCatalog.JAWS.get(shape, GearCatalog.JAWS[&"normal"])["squeeze"])


static func face_depth(x: float, y: float, female: bool = false, jaw_shape: StringName = &"normal") -> float:
	# Visage low poly (`LowPolyHead`) ; hors de sa surface, l'ancienne forme
	# ellipsoïdale.
	var low := LowPolyHead.depth(x, y, female, jaw_squeeze(female, jaw_shape))
	if not is_nan(low):
		return low
	var size := 0.96 if female else 1.0
	var jaw := jaw_squeeze(female, jaw_shape)
	var chin := 0.04 if female else 0.08
	var dy := (y - HEAD_CENTER.y) / (size * (HEAD_RADII.y if y > HEAD_CENTER.y else HEAD_RADII.z))
	dy = clampf(dy, -1.0, 1.0)
	var ring := sqrt(1.0 - dy * dy)
	var t := maxf(-dy, 0.0)
	var half_width := size * HEAD_RADII.x * jaw_width(t, jaw, female) * ring
	var side := clampf(x / maxf(half_width, 0.0001), -1.0, 1.0)
	var front := ring * sqrt(1.0 - side * side)
	var depth := front * HEAD_RADII.w * (1.0 - 0.12 * t * t) * (1.0 + chin * t)
	return HEAD_CENTER.z - size * depth - face_relief(x, y, female) * front


## Largeur de la tête sous le centre (`t` : 0 au centre, 1 sous le menton) :
## la mâchoire se resserre vers le menton (`jaw`), mais garde son angle,
## plus marqué chez un homme.
static func jaw_width(t: float, jaw: float, female: bool) -> float:
	return 1.0 - jaw * t * t + (0.035 if female else 0.08) * 4.0 * t * (1.0 - t)


## Relief du visage (m, vers l'avant) au point (`x`, `y`) du repère de la
## tête : arcade sourcilière, pommettes, avancée du museau sous le nez,
## menton ; tempes un peu creusées. Plus doux chez une femme.
static func face_relief(x: float, y: float, female: bool) -> float:
	var ax := absf(x)
	var relief := (0.0025 if female else 0.005) * _bump(x / 0.05, (y - 0.214) / 0.011)
	relief += (0.005 if female else 0.0045) * _bump((ax - 0.056) / 0.024, (y - 0.166) / 0.017)
	relief += 0.004 * _bump(x / 0.03, (y - 0.124) / 0.022)
	relief += (0.003 if female else 0.006) * _bump(x / 0.022, (y - 0.074) / 0.014)
	relief -= 0.003 * _bump((ax - 0.074) / 0.02, (y - 0.218) / 0.025)
	return relief


static func _bump(u: float, v: float) -> float:
	return exp(-(u * u + v * v))


## Nez : arête qui part d'entre les yeux, bout arrondi, ailes et narines,
## ancré dans la surface du visage (`face_depth`).
static var _nose_cache: Dictionary = {}


## `shape` : forme choisie (`GearCatalog.NOSES` : largeur, avancée, bosse de
## l'arête, bout tombant).
static func _nose_mesh(female: bool, shape: StringName = &"straight", jaw_shape: StringName = &"normal") -> ArrayMesh:
	var variant := "%s/%s/%s" % [female, shape, jaw_shape]
	if _nose_cache.has(variant):
		return _nose_cache[variant]
	var k := 0.85 if female else 1.0
	var form: Dictionary = GearCatalog.NOSES.get(shape, GearCatalog.NOSES[&"straight"])
	var wide: float = form["width"]
	var out: float = form["projection"]
	var hump: float = form["hump"]
	var droop: float = form["droop"]
	# Points (côté gauche, x ≥ 0 ; le droit en miroir) : x, y, avancée devant
	# la peau de l'axe du visage (m). L'arête entre les yeux est dans la tête
	# même (`LowPolyHead`) ; le nez en sort sous la racine.
	# Arête (axe) : racine sous la peau, dos, pointe, columelle, sous-nasal.
	# Flancs : bord du dos, lobule de la pointe, aile et son sillon, dessous
	# de la narine. Contour (« e* ») : sur la peau, enfoncé de 1,5 mm ; les
	# flancs en sortent sous un angle franc (posés à fleur, ils la croisaient
	# en lamelles qui scintillaient).
	var spec := {
		"d0": Vector3(0.0, 0.183, -0.003), "d1": Vector3(0.0, 0.168, 0.008),
		"d2": Vector3(0.0, 0.154, 0.021), "tip": Vector3(0.0, 0.146, 0.0275),
		"col": Vector3(0.0, 0.1385, 0.0195), "sub": Vector3(0.0, 0.1345, -0.002),
		"b1": Vector3(0.0085, 0.166, 0.006), "b2": Vector3(0.01, 0.153, 0.0145),
		"lob": Vector3(0.0085, 0.1455, 0.0215), "ala_top": Vector3(0.0135, 0.1495, 0.008),
		"ala": Vector3(0.0175, 0.1415, 0.0065), "nb": Vector3(0.0065, 0.1385, 0.016),
		"nos": Vector3(0.009, 0.137, 0.0075),
		"e0": Vector3(0.0105, 0.177, -0.0015), "e1": Vector3(0.0155, 0.161, -0.0015),
		"e2": Vector3(0.021, 0.145, -0.0015), "e3": Vector3(0.0165, 0.1355, -0.0015),
		"e4": Vector3(0.0065, 0.1335, -0.0015),
	}
	# Faces du côté gauche (reflétées à droite) : dos, flanc, pointe, aile,
	# dessous (columelle, narine).
	var left := [
		["d0", "d1", "b1"], ["d0", "b1", "e0"], ["e0", "b1", "e1"],
		["d1", "d2", "b2"], ["d1", "b2", "b1"], ["b1", "b2", "ala_top"], ["b1", "ala_top", "e1"], ["e1", "ala_top", "e2"],
		["d2", "tip", "lob"], ["d2", "lob", "b2"], ["b2", "lob", "ala"], ["b2", "ala", "ala_top"], ["ala_top", "ala", "e2"],
		["tip", "col", "nb"], ["tip", "nb", "lob"], ["lob", "nb", "nos"], ["lob", "nos", "ala"], ["ala", "nos", "e3"], ["ala", "e3", "e2"],
		["col", "sub", "e4"], ["col", "e4", "nb"], ["nb", "e4", "nos"], ["nos", "e4", "e3"],
	]
	var axis_depth := func(y: float) -> float: return face_depth(0.0, y, female, jaw_shape)
	var place := func(key: String, p: Vector3, mirror: float) -> Vector3:
		var x := p.x * wide * mirror
		var y := p.y
		var rise := p.z
		if not key.begins_with("e"):
			rise *= out
			# Bosse de l'arête (aquilin) : sur le haut du dos, à peine sur ses
			# bords.
			if key == "d1":
				rise += hump * 0.8
			elif key == "b1":
				rise += hump * 0.4
			if key in ["tip", "lob", "col", "nb"]:
				y -= droop
		x *= k
		y = 0.142 + (y - 0.142) * k
		rise *= k
		# Contour : sur la peau à son propre endroit ; le reste : devant la
		# peau de l'axe, pour un dos droit quelle que soit la facette dessous.
		var skin: float = face_depth(x, y, female, jaw_shape) if key.begins_with("e") else axis_depth.call(y)
		return Vector3(x, y, skin - rise)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	for mirror: float in [1.0, -1.0]:
		for tri: Array in left:
			var a: Vector3 = place.call(tri[0], spec[tri[0]], mirror)
			var b: Vector3 = place.call(tri[1], spec[tri[1]], mirror)
			var c: Vector3 = place.call(tri[2], spec[tri[2]], mirror)
			# Vers l'extérieur : à l'opposé de l'axe du nez, derrière la peau.
			var centroid := (a + b + c) / 3.0
			var core := Vector3(0.0, centroid.y, axis_depth.call(centroid.y) + 0.01)
			if (b - a).cross(c - a).dot(centroid - core) > 0.0:
				var swap := b
				b = c
				c = swap
			tool.add_vertex(a)
			tool.add_vertex(b)
			tool.add_vertex(c)
	# Facettes, comme la tête low poly : une normale par face.
	tool.generate_normals()
	_nose_cache[variant] = tool.commit()
	return _nose_cache[variant]


## Épaisseur (m) de la chevelure selon la coiffure.
const HAIR_THICKNESS := {&"military": 0.0038, &"short": 0.007, &"ponytail": 0.008, &"bun": 0.008, &"long": 0.009}


## Point de la surface de la tête dans la direction `d` (sphère unité,
## avant vers -z), relief compris.
static func _head_point(d: Vector3, female: bool, jaw: float) -> Vector3:
	var chin := 0.04 if female else 0.08
	var size := 0.96 if female else 1.0
	var t := maxf(-d.y, 0.0)
	var x := d.x * HEAD_RADII.x * jaw_width(t, jaw, female)
	var y := d.y * (HEAD_RADII.y if d.y > 0.0 else HEAD_RADII.z)
	var z := d.z * HEAD_RADII.w * (1.0 - 0.12 * t * t)
	if d.z < 0.0:
		z *= 1.0 + chin * t
	# Même répartition des directions que l'ancienne tête ellipsoïdale,
	# surface de la tête low poly (`LowPolyHead`).
	var point := HEAD_CENTER + Vector3(x, y, z) * size
	return LowPolyHead.point(point - LowPolyHead.ORIGIN, female, jaw)


static var _hair_cache: Dictionary = {}


## Chevelure low poly à facettes : la surface du crâne décollée de
## `thickness`, du sommet à la ligne d'implantation. Mèches en relief du
## sommet vers le bord (une colonne sur deux plus épaisse), qui se terminent
## en pointes sur la ligne d'implantation ; le bord s'amincit sur ses derniers
## centimètres.
## Ligne d'implantation : front, tempes dégarnies, pattes devant les
## oreilles chez un homme, nuque.
## `strip` (demi-largeur sur la sphère unité, 0 : aucune) : chevelure limitée
## à une bande du front à l'arrière du crâne (coupe militaire, à
## l'iroquoise), sans descendre sous la ligne d'implantation au front.
static func _hair_mesh(female: bool, jaw_shape: StringName, thickness: float, strip: float = 0.0) -> ArrayMesh:
	var variant := "%s/%s/%s/%s/facets" % [female, jaw_shape, thickness, strip]
	if _hair_cache.has(variant):
		return _hair_cache[variant]
	var jaw := jaw_squeeze(female, jaw_shape)
	const ROWS := 7
	const COLUMNS := 32
	var grid: Array = []
	var normals: Array = []
	for j in COLUMNS:
		var phi := TAU * j / COLUMNS
		var ridge := j % 2 == 0
		# Pointe de mèche : les colonnes en relief descendent un peu plus bas.
		var line := acos(clampf(_hairline(absf(wrapf(phi, -PI, PI)), female), -0.98, 0.98))
		if strip > 0.0:
			# Dans la bande : |x| = sin(θ)·|sin(φ)| < strip ; derrière, elle
			# s'arrête un peu sous le sommet de l'arrière du crâne.
			var across := absf(sin(phi))
			var limit := asin(clampf(strip / across, 0.0, 1.0)) if across > strip else PI
			line = minf(line, minf(limit, acos(-0.15)))
		var edge := line + (0.07 if ridge else -0.02)
		var column: Array[Vector3] = []
		var column_normals: Array[Vector3] = []
		for i in ROWS + 1:
			var f := float(i) / ROWS
			# Rangées plus serrées vers le bord, où le crâne s'incurve le plus.
			var theta := edge * sin(f * PI * 0.5)
			# Mèches peignées : elles tournent un peu autour du crâne en
			# descendant.
			var turn := phi + 0.12 * f * sin(phi * 2.0)
			var d := Vector3(sin(theta) * sin(turn), cos(theta), -sin(theta) * cos(turn))
			var normal := Vector3(d.x / HEAD_RADII.x, d.y / HEAD_RADII.y, d.z / HEAD_RADII.w).normalized()
			var fade := smoothstep(0.0, 0.16, edge - theta)
			# Relief des mèches : nul au sommet (épi), plein à mi-hauteur.
			var lock := (0.45 if ridge else -0.15) * smoothstep(0.0, 0.35, f)
			# Marge : les arêtes du crâne low poly dépassent un peu de la
			# surface lissée lue par `_head_point`.
			var depth := thickness * (1.0 + lock) + 0.0015
			# Épaisseur minimale au bord : les grandes facettes droites de la
			# chevelure ne passent pas sous les sommets du crâne.
			column.append(_head_point(d, female, jaw) + normal * lerpf(0.0025, depth, fade))
			column_normals.append(normal)
		grid.append(column)
		normals.append(column_normals)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	for j in COLUMNS:
		var next := (j + 1) % COLUMNS
		var a_col: Array = grid[j]
		var b_col: Array = grid[next]
		for i in ROWS:
			var quad: Array = [a_col[i], a_col[i + 1], b_col[i + 1], b_col[i]]
			# Dehors : la normale du crâne sous la face.
			var outward: Vector3 = normals[j][i] + normals[j][i + 1] + normals[next][i] + normals[next][i + 1]
			for t: Array in [[quad[0], quad[1], quad[2]], [quad[0], quad[2], quad[3]]]:
				var a: Vector3 = t[0]
				var b: Vector3 = t[1]
				var c: Vector3 = t[2]
				if (b - a).cross(c - a).length_squared() < 1e-12:
					continue
				# Faces avant dans le sens horaire, vues du dehors.
				if (b - a).cross(c - a).dot(outward) > 0.0:
					var swap := b
					b = c
					c = swap
				tool.add_vertex(a)
				tool.add_vertex(b)
				tool.add_vertex(c)
	tool.generate_normals()
	_hair_cache[variant] = tool.commit()
	return _hair_cache[variant]


## Hauteur (sphère unité) de la ligne d'implantation des cheveux selon
## l'angle `angle` autour de la tête (0 : devant, PI : derrière).
static func _hairline(angle: float, female: bool) -> float:
	# Front, tempes, au-dessus de l'oreille, derrière l'oreille, nuque.
	var stops := [[0.0, 0.6 if female else 0.62], [0.7, 0.5 if female else 0.46], [1.4, 0.1], [1.9, -0.3], [2.5, -0.66 if female else -0.62], [PI, -0.72 if female else -0.68]]
	var height: float = stops[stops.size() - 1][1]
	for k in stops.size() - 1:
		var a: Array = stops[k]
		var b: Array = stops[k + 1]
		if angle <= b[0]:
			height = lerpf(a[1], b[1], smoothstep(a[0], b[0], angle))
			break
	if not female:
		# Pattes devant les oreilles.
		height -= 0.32 * exp(-pow((angle - 1.3) / 0.09, 2.0))
	return height


## Lèvres à facettes, dans le repère de la bouche (origine : la peau à
## l'axe, à `MOUTH_HEIGHT`) : elles suivent la courbure du visage
## (`face_depth`, relevée de `rise` sur une barbe), coins rentrés vers les
## joues. Supérieure plus fine, à l'arc de Cupidon ; inférieure plus charnue.
static var _lips_cache: Dictionary = {}
## Colonnes des lèvres (part de la demi-largeur).
const LIP_COLUMNS: Array[float] = [-1.0, -0.78, -0.5, -0.22, 0.0, 0.22, 0.5, 0.78, 1.0]


static func _lip_mesh(female: bool, jaw_shape: StringName, rise: float, upper: bool) -> ArrayMesh:
	var key := "%s/%s/%s/%s" % [female, jaw_shape, snappedf(rise, 0.0001), upper]
	if _lips_cache.has(key):
		return _lips_cache[key]
	var half_width := 0.026 if female else 0.027
	# Hauteur et avancée de la lèvre (m).
	var height := (0.0078 if female else 0.0064) if upper else (0.0095 if female else 0.0082)
	var forward := (0.0062 if female else 0.0052) if upper else (0.0075 if female else 0.0066)
	var center := face_depth(0.0, MOUTH_HEIGHT, female, jaw_shape)
	var side := 1.0 if upper else -1.0
	# Rangées : bord de la lèvre, bombé, commissure (y = 0).
	var rows: Array = []
	for f: float in [1.0, 0.55, 0.0]:
		var row: Array[Vector3] = []
		for u in LIP_COLUMNS:
			var spread := maxf(1.0 - u * u, 0.0)
			var edge := height * pow(spread, 0.65)
			if upper:
				# Arc de Cupidon : creux au milieu, pointes de part et d'autre.
				edge *= 1.0 - 0.28 * exp(-pow(u / 0.12, 2.0)) + 0.14 * exp(-pow((absf(u) - 0.24) / 0.12, 2.0))
			var y := side * edge * f
			var x := u * half_width
			var skin := face_depth(x, MOUTH_HEIGHT + y, female, jaw_shape) - center
			# Bombé : nul au bord de la lèvre et à la commissure, plein entre.
			var bulge := forward * sqrt(spread) * (0.55 if f == 0.0 else (1.0 if f == 0.55 else 0.1))
			# Coins enfoncés d'un millimètre dans la joue.
			var tuck := 0.001 * smoothstep(0.7, 1.0, absf(u))
			row.append(Vector3(x, y, skin - bulge + tuck))
		rows.append(row)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	for r in rows.size() - 1:
		for c in LIP_COLUMNS.size() - 1:
			var a: Vector3 = rows[r][c]
			var b: Vector3 = rows[r][c + 1]
			var d: Vector3 = rows[r + 1][c]
			var e: Vector3 = rows[r + 1][c + 1]
			# Faces avant vues de devant (-Z), sens horaire : l'ordre dépend
			# de la lèvre (rangées vers le bas ou vers le haut).
			var tris: Array = [a, d, b, b, d, e] if upper else [a, b, d, b, e, d]
			for vertex: Vector3 in tris:
				tool.add_vertex(vertex)
	tool.generate_normals()
	_lips_cache[key] = tool.commit()
	return _lips_cache[key]


## Intérieur de la bouche : voile sombre posé sur la peau, sous les lèvres, d'un
## centimètre de haut (l'animation l'étire à l'ouverture).
static func _mouth_inside_mesh(female: bool, jaw_shape: StringName, rise: float) -> ArrayMesh:
	var key := "inside/%s/%s/%s" % [female, jaw_shape, snappedf(rise, 0.0001)]
	if _lips_cache.has(key):
		return _lips_cache[key]
	var half_width := 0.022 if female else 0.023
	var center := face_depth(0.0, MOUTH_HEIGHT, female, jaw_shape)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = []
	for k in 9:
		var angle := TAU * k / 8.0
		var x := cos(angle) * half_width
		var y := sin(angle) * 0.005
		# Juste devant la peau (le visage n'a pas de trou), derrière les lèvres.
		points.append(Vector3(x, y, face_depth(x, MOUTH_HEIGHT, female, jaw_shape) - center - 0.0006))
	var middle := Vector3(0.0, 0.0, -0.0006)
	for k in 8:
		for vertex: Vector3 in [middle, points[k], points[k + 1]]:
			tool.add_vertex(vertex)
	tool.generate_normals()
	_lips_cache[key] = tool.commit()
	return _lips_cache[key]


## Volume de la tête ; `female` : un peu plus petite, mâchoire plus fine et
## menton moins avancé.
static func _head_mesh(female: bool = false, jaw_shape: StringName = &"normal") -> ArrayMesh:
	# Tête low poly à facettes : arcade, orbites, pommettes, angle de la
	# mâchoire.
	return LowPolyHead.mesh(female, jaw_squeeze(female, jaw_shape))


## Yeux (blanc et iris) et sourcils.
## Les iris et les paupières sont animés par `_animate_face`.
func _build_eyes() -> void:
	var form: Dictionary = GearCatalog.EYES.get(outfit.eyes if outfit else &"normal", GearCatalog.EYES[&"normal"])
	_lid_open = form["lid"]
	var spacing: float = form["spacing"]
	for side: float in [-1.0, 1.0]:
		# Globe à facettes, enfoncé dans l'orbite : seul son devant dépasse,
		# en amande (hauteur selon la forme des yeux).
		# Globe profond : ses bords plongent franchement sous la peau. Aplati,
		# il la croisait presque à plat en bas de l'œil, et cette limite
		# sautait de plusieurs pixels au moindre mouvement (scintillement).
		var white := _mesh(_head, _facet_ball(10, 6), Vector3(spacing * side, 0.192, EYE_DEPTH + 0.0035), _m_eye)
		white.scale = Vector3(0.0125, 0.0125 * form["height"], 0.0095)
		var iris := _pivot(_head, IRIS_REST * Vector3(side, 1.0, 1.0), "Iris")
		_mesh(iris, _facet_ball(8, 4), Vector3.ZERO, _m_iris).scale = Vector3(0.0055, 0.0055, 0.0028)
		_irises.append(iris)
		# Ligne des cils sur le bord haut de l'œil, derrière la paupière qui
		# la couvre en se fermant.
		var lash := _box(_head, Vector3(0.023, 0.0016, 0.002), Vector3(spacing * side, 0.192 + 0.0125 * form["height"] - 0.0017, EYE_DEPTH - 0.0046), _m_dark)
		lash.rotation.z = 0.08 * side
		# Paupière : pivot au bord supérieur de l'œil, aplati quand l'œil est
		# ouvert, étiré vers le bas pour le fermer.
		var lid := _pivot(_head, Vector3(spacing * side, 0.2, EYE_DEPTH), "Eyelid")
		_mesh(lid, _facet_ball(10, 6), Vector3(0.0, -0.008, -0.001), _m_face).scale = Vector3(0.0155, 0.01, 0.0095)
		lid.scale.y = _lid_open
		_lids.append(lid)
		# Sourcil à facettes sur l'arcade, pivot en son milieu (animé).
		var pivot := Vector3(0.038 * side, 0.211, face_depth(0.038 * side, 0.211, _female, _jaw) - 0.002)
		var brow := _mesh(_head, _brow_mesh(side, _female, _jaw, pivot), pivot, _m_hair)
		brow.rotation.z = -0.12 * side
		_brows.append(brow)


static var _brow_cache: Dictionary = {}


## Sourcil low poly, dans le repère de son pivot `pivot` : bande qui suit
## l'arcade (`face_depth`), épaisse côté nez, arquée, effilée en pointe vers
## la tempe ; bombée en son milieu. Plus fin et plus arqué chez une femme.
static func _brow_mesh(side: float, female: bool, jaw_shape: StringName, pivot: Vector3) -> ArrayMesh:
	var key := "%s/%s/%s" % [side, female, jaw_shape]
	if _brow_cache.has(key):
		return _brow_cache[key]
	var COLUMNS := 8 if female else 6
	var rows: Array = []
	for c in COLUMNS + 1:
		var u := float(c) / COLUMNS
		var x := side * lerpf(0.017, 0.06, u)
		# Arc : sommet aux deux tiers, la queue redescend.
		var arch := 0.006 * sin(u * PI * 0.85)
		var y := 0.207 + arch - 0.005 * u * u
		var height := lerpf(0.0105, 0.0014, pow(u, 1.3))
		if female:
			# Femme : tête assez pleine côté nez, montée droite jusqu'à une
			# pointe d'arc aux deux tiers, queue fine qui redescend ; un peu
			# plus près de l'œil.
			x = side * lerpf(0.018, 0.058, u)
			var peak := 0.65
			arch = 0.0065 * (u / peak if u < peak else 1.0 - 1.1 * pow((u - peak) / (1.0 - peak), 1.2))
			y = 0.2055 + arch
			height = lerpf(0.0052, 0.0068, smoothstep(0.0, 0.2, u)) if u < 0.3 else lerpf(0.0068, 0.0011, pow((u - 0.3) / 0.7, 1.1))
		var column: Array[Vector3] = []
		for f: float in [-0.5, 0.0, 0.5]:
			var py := y + f * height
			var rise := 0.0022 if f == 0.0 else 0.0008
			column.append(Vector3(x, py, face_depth(x, py, female, jaw_shape) - rise) - pivot)
		rows.append(column)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0xFFFFFFFF)
	var facing := Vector3(0.0, 0.0, -1.0)
	for c in COLUMNS:
		for r in 2:
			var quad: Array = [rows[c][r], rows[c][r + 1], rows[c + 1][r + 1], rows[c + 1][r]]
			for t: Array in [[quad[0], quad[1], quad[2]], [quad[0], quad[2], quad[3]]]:
				var a: Vector3 = t[0]
				var b: Vector3 = t[1]
				var cc: Vector3 = t[2]
				if (b - a).cross(cc - a).length_squared() < 1e-14:
					continue
				if (b - a).cross(cc - a).dot(facing) > 0.0:
					var swap := b
					b = cc
					cc = swap
				tool.add_vertex(a)
				tool.add_vertex(b)
				tool.add_vertex(cc)
	tool.generate_normals()
	_brow_cache[key] = tool.commit()
	return _brow_cache[key]


## Paupières (clignements, yeux mi-clos de douleur, fermés une fois mort ou
## inconscient) et regard : les iris visent `look_target`, sinon errent.
func _animate_face(delta: float) -> void:
	if _lids.is_empty():
		return
	_blink_wait -= delta
	if _blink_wait <= 0.0:
		_blink_wait = _cosmetic.randf_range(2.0, 5.0)
		_blink_time = 0.0
	_blink_time += delta
	var blink := 1.0 - absf(_blink_time / BLINK_DURATION * 2.0 - 1.0) if _blink_time < BLINK_DURATION else 0.0
	_effort = lerpf(_effort, effort, 1.0 - exp(-10.0 * delta))
	_pain = lerpf(_pain, pain, 1.0 - exp(-(16.0 if pain > _pain else 4.0) * delta))
	var sighting := aiming and is_armed and not is_dead and _sling < 0.5
	_aim_face = move_toward(_aim_face, 1.0 if sighting else 0.0, delta * 5.0)
	var load := maxf(burden, 1.0 if carrying else 0.0)
	var strain := clampf((move_ratio - 1.2) / 0.6, 0.0, 1.0) * load if not is_dead else 0.0
	_strain = lerpf(_strain, strain, 1.0 - exp(-4.0 * delta))
	_shout_left = maxf(_shout_left - delta, 0.0)
	_shout = move_toward(_shout, 1.0 if _shout_left > 0.0 and not is_dead else 0.0, delta * 8.0)
	_squint = 0.55 * _pain + 0.3 * maxf(_effort, _strain) + 0.2 * _aim_face
	_animate_expression()
	var closed := maxf(blink, _squint)
	if is_dead:
		closed = 1.0
	for i in _lids.size():
		# En visée, l'œil gauche se ferme (l'œil droit est au viseur).
		var lid_closed := maxf(closed, 0.85 * _aim_face) if i == 0 else closed
		_lids[i].scale.y = lerpf(_lid_open, 1.0, lid_closed)
	# Regard : vers la cible, ou petits mouvements au hasard.
	_gaze_wait -= delta
	if _gaze_wait <= 0.0:
		_gaze_wait = _cosmetic.randf_range(0.8, 2.5)
		_gaze_idle = Vector2(_cosmetic.randf_range(-1.0, 1.0), _cosmetic.randf_range(-0.6, 0.4))
	var gaze := _gaze_idle * 0.6
	if look_target != Vector3.INF and is_inside_tree():
		var local := _skull.global_transform.affine_inverse() * look_target - HEAD_CENTER
		if local.length_squared() > 0.0001:
			local = local.normalized()
			gaze = Vector2(clampf(local.x * 3.0, -1.0, 1.0), clampf(local.y * 3.0, -1.0, 1.0))
	_gaze = _gaze.lerp(gaze, 1.0 - exp(-20.0 * delta))
	for i in _irises.size():
		var side := -1.0 if i == 0 else 1.0
		_irises[i].position = IRIS_REST * Vector3(side, 1.0, 1.0) + Vector3(_gaze.x * 0.0045, _gaze.y * 0.0022, 0.0)


## Sourcils froncés (effort) ou relevés au milieu (douleur), lèvres serrées
## ou bouche ouverte.
## Effort (sourcils froncés, lèvres serrées), douleur (sourcils relevés au
## milieu, bouche entrouverte), visée (sourcils bas et froncés), course
## chargée (grimace : lèvres étirées et serrées), cri (bouche grande
## ouverte, sourcils levés).
func _animate_expression() -> void:
	var strain := maxf(_effort, _strain)
	for i in _brows.size():
		var side := -1.0 if i == 0 else 1.0
		_brows[i].position.y = 0.211 - 0.004 * strain + 0.003 * _pain - 0.003 * _aim_face + 0.005 * _shout
		_brows[i].rotation.z = side * (-0.12 + 0.42 * strain - 0.35 * _pain + 0.25 * _aim_face - 0.15 * _shout)
	if _mouth:
		# Lèvres étirées et serrées à l'effort, pincées de douleur ; la
		# lèvre inférieure descend pour ouvrir (entrouverte de douleur, grande
		# ouverte au cri, mâchoire tombée).
		var gap := 0.006 * _pain + 0.02 * _shout
		_mouth.scale = Vector3(1.0 + 0.17 * strain + 0.1 * _strain - 0.12 * _pain - 0.06 * _shout, 1.0 - 0.35 * strain, 1.0 + 0.1 * _pain + 0.2 * _shout)
		_mouth.position.y = _mouth_rest_y - 0.003 * _shout
		_upper_lip.position.y = 0.15 * gap
		_lower_lip.position.y = -gap
		_lower_lip.position.z = 0.25 * gap
		var open := gap > 0.0008
		_mouth_inner.visible = open
		_teeth.visible = open
		_mouth_inner.scale = Vector3(1.0, maxf(gap / 0.01, 0.05), 1.0)
		_mouth_inner.position.y = -0.4 * gap


## Crie (alerte donnée) : bouche grande ouverte pendant `duration` s.
func shout(duration: float = 1.4) -> void:
	_shout_left = duration


## Lacet de la tête vers `look_target` (repère du modèle), borné à ±`limit`.
func _look_yaw(limit: float) -> float:
	if look_target == Vector3.INF or not is_inside_tree():
		return NAN
	var local := to_local(look_target)
	if Vector2(local.x, local.z).length_squared() < 0.01:
		return NAN
	return clampf(atan2(-local.x, -local.z) - _torso_yaw, -limit, limit)


## Casquette, chapeau de brousse ou bonnet, dans la couleur du couvre-chef.
func _build_soft_headwear(kind: StringName) -> void:
	var dome := LowPoly.dome(0.121, 0.121, 14, 4)
	var hat := _mesh(_head, dome, Vector3(0.0, 0.2, 0.005), _m_helmet)
	hat.name = "Headwear"
	match kind:
		&"cap":
			hat.scale = Vector3(1.0, 0.97, 1.06)
			var brim := _box(_head, Vector3(0.15, 0.012, 0.1), Vector3(0.0, 0.205, -0.16), _m_helmet)
			brim.rotation.x = 0.12
		&"boonie":
			hat.scale = Vector3(1.03, 1.05, 1.08)
			_cylinder(_head, 0.2, 0.01, Vector3(0.0, 0.205, 0.005), _m_helmet)
		&"beret":
			# Béret penché sur le côté droit.
			hat.scale = Vector3(1.12, 0.55, 1.08)
			hat.position = Vector3(-0.012, 0.255, 0.0)
			hat.rotation.z = -0.25
			_tapered(_head, 0.112, 0.114, 0.022, Vector3(0.0, 0.25, 0.006), _m_dark).scale.z = 1.08
			_box(_head, Vector3(0.025, 0.03, 0.006), Vector3(0.05, 0.27, -0.118), _m_steel)
		&"beanie":
			hat.scale = Vector3(1.02, 1.2, 1.07)
			hat.position.y = 0.19
			_cylinder(_head, 0.124, 0.04, Vector3(0.0, 0.2, 0.005), _m_helmet).scale = Vector3(1.0, 1.0, 1.07)


## Écart des coquilles auditives au centre de la tête : coussinets
## appuyés sur les tempes.
const EAR_CUP_OFFSET := 0.112
## Hauteur du sommet de l'arceau, selon ce qui couvre la tête (il passe
## par-dessus).
const HEADBAND_TOPS := {&"none": 0.318, &"cap": 0.318, &"boonie": 0.336, &"beret": 0.334, &"beanie": 0.342}


## Protection auditive : coquilles, couvercles, coussinets et micro
## (`offset` : écart des coquilles au centre de la tête).
func _build_ear_cups(offset: float = EAR_CUP_OFFSET) -> void:
	for side: float in [-1.0, 1.0]:
		var cup := _cylinder(_head, 0.052, 0.04, Vector3((offset + 0.013) * side, 0.15, 0.005), _m_coyote if _multicam else _m_gear)
		cup.name = "EarCup"
		cup.rotation.z = PI / 2.0
		var cap := _cylinder(_head, 0.036, 0.014, Vector3((offset + 0.038) * side, 0.15, 0.005), _m_weapon)
		cap.rotation.z = PI / 2.0
		var cushion := _cylinder(_head, 0.048, 0.012, Vector3((offset - 0.012) * side, 0.15, 0.005), _m_weapon)
		cushion.rotation.z = PI / 2.0
	# Micro sur perche, devant la bouche.
	var boom := _box(_head, Vector3(0.01, 0.01, 0.11), Vector3(-offset, 0.13, -0.07), _m_weapon)
	boom.rotation.y = -0.45
	_sphere(_head, 0.014, Vector3(-offset + 0.035, 0.125, -0.12), _m_gear)


## Arceau du casque audio (sans casque balistique) : bande courbe qui passe
## au sommet de la tête (`top_y`), coussin sous le sommet, et descend dans
## les coquilles par deux coulisses réglables.
func _build_headband(top_y: float, offset: float = EAR_CUP_OFFSET) -> void:
	var half_width := offset + 0.013
	var center := HEAD_CENTER.y
	var rise := top_y - center
	var steps := 16
	var points: Array[Vector3] = []
	for i in steps + 1:
		var angle := lerpf(-PI / 2.0, PI / 2.0, float(i) / steps)
		points.append(Vector3(half_width * sin(angle), center + rise * cos(angle), 0.005))
	for i in steps:
		# Segments un peu allongés : pas de fente entre eux.
		var a := points[i]
		var b := points[i + 1]
		var middle := (a + b) * 0.5
		_strap(middle + (a - middle) * 1.15, middle + (b - middle) * 1.15, 0.026, 0.008, _m_weapon).name = "Headband"
		# Coussin sous le sommet de l'arceau.
		if absf(i + 0.5 - steps * 0.5) < steps * 0.2:
			var inward := (Vector3(0.0, center, 0.005) - middle).normalized() * 0.008
			_strap(a + inward, b + inward, 0.032, 0.008, _m_gear)
	for side: float in [-1.0, 1.0]:
		# Coulisse : fourche qui entre dans le haut de la coquille.
		_box(_head, Vector3(0.012, 0.045, 0.03), Vector3(half_width * side, center - 0.005, 0.005), _m_steel)


## Casque balistique « high cut » d'opérateur : coque découpée au-dessus des
## oreilles et descendant sur la nuque, bordure caoutchouc et doublure,
## rails latéraux courbes (lampe, adaptateurs du casque audio), support de
## JVN, scratchs, contrepoids et jugulaire. Les accessoires sont
## posés sur la coque (`_shell_frame`) pour en épouser la forme.
func _build_operator_helmet(nvg: bool, headset: bool) -> void:
	var shell := MeshInstance3D.new()
	shell.name = "Helmet"
	shell.mesh = _helmet_mesh()
	shell.set_surface_override_material(0, _m_helmet)
	shell.set_surface_override_material(1, _m_weapon)
	shell.set_surface_override_material(2, _m_dark)
	_head.add_child(shell)
	# Scratchs du dessus (avec le marqueur d'équipe) et de l'arrière.
	_shell_box(Vector3(0.085, 0.005, 0.07), 0.42, 0.0, 0.002, _m_gear)
	_shell_box(Vector3(0.03, 0.012, 0.03), 0.42, 0.0, 0.01, _m_team)
	_shell_box(Vector3(0.1, 0.005, 0.05), 1.05, PI, 0.002, _m_gear, false)
	for side: float in [-1.0, 1.0]:
		# Rail latéral courbe, crénelé, au-dessus de la découpe.
		_shell_band(1.08, side * 0.95, side * 2.05, 0.026, 0.012, 0.006, _m_coyote, 9, true)
		if headset:
			# Bras qui relie la coquille auditive au rail.
			var top := _helmet_point(1.12, side * PI / 2.0) + _helmet_normal(1.12, side * PI / 2.0) * 0.012
			_strap(top, Vector3((EAR_CUP_OFFSET + 0.023) * side, 0.185, 0.005), 0.016, 0.01, _m_coyote)
		# Jugulaire : sangles devant et derrière l'oreille, jusqu'au menton.
		var chin := Vector3(0.05 * side, 0.072, -0.075)
		for phi: float in [side * 1.15, side * 2.05]:
			var anchor := _helmet_point(_helmet_edge(phi) - 0.04, phi)
			_strap(anchor, chin, 0.012, 0.004, _m_weapon)
	_box(_head, Vector3(0.1, 0.012, 0.03), Vector3(0.0, 0.066, -0.076), _m_weapon).name = "ChinCup"
	if headset:
		_build_ear_cups()
	# Lampe tactique sur l'avant du rail droit.
	var lamp := _pivot(_head, Vector3.ZERO, "Lamp")
	lamp.transform = _shell_frame(1.08, 1.12, 0.03, false)
	var body := _cylinder(lamp, 0.015, 0.075, Vector3.ZERO, _m_weapon)
	body.rotation.x = PI / 2.0
	var glass := _cylinder(lamp, 0.013, 0.004, Vector3(0.0, 0.0, -0.039), _m_steel)
	glass.rotation.x = PI / 2.0
	_box(lamp, Vector3(0.016, 0.02, 0.02), Vector3(0.0, -0.016, 0.0), _m_weapon)
	# Support de JVN : platine épousant le front, réceptacle.
	var shroud := _pivot(_head, Vector3.ZERO, "Shroud")
	shroud.transform = _shell_frame(1.2, 0.0, 0.004)
	_box(shroud, Vector3(0.075, 0.008, 0.06), Vector3.ZERO, _m_coyote)
	_box(shroud, Vector3(0.042, 0.02, 0.03), Vector3(0.0, 0.012, 0.0), _m_coyote)
	if _multicam:
		_build_mc_helmet_patches()
	if nvg:
		# GPNVG-18 relevées : bras articulé, l'appareil basculé vers le ciel
		# au-dessus du front.
		var raised := _pivot(_head, Vector3.ZERO, "NvgRaised")
		_strap(shroud.transform * Vector3(0.0, 0.02, 0.0), Vector3(0.0, 0.3, -0.13), 0.026, 0.018, _m_weapon, raised)
		var up := _pivot(raised, Vector3(0.0, 0.318, -0.128), "Gpnvg")
		up.rotation.x = deg_to_rad(68.0)
		_build_gpnvg(up)
		# Abaissées : le bras descend du support, le boîtier passe devant le
		# front, les quatre tubes devant les yeux.
		var lowered := _pivot(_head, Vector3.ZERO, "NvgLowered")
		_strap(shroud.transform * Vector3(0.0, 0.02, 0.0), Vector3(0.0, 0.235, -0.165), 0.026, 0.018, _m_weapon, lowered)
		_build_gpnvg(_pivot(lowered, Vector3(0.0, 0.225, -0.165), "Gpnvg"))
		_show_nvg()
		# Contrepoids (pochette) sur la nuque.
		_shell_box(Vector3(0.11, 0.035, 0.055), 1.42, PI, 0.016, _m_gear, false)
		_shell_box(Vector3(0.112, 0.008, 0.02), 1.32, PI, 0.032, _m_gear, false)


## Jumelles panoramiques GPNVG-18 dans le repère `parent` (boîtier à
## l'origine, objectifs vers -Z) : pont large, deux tubes centraux devant
## les yeux (avec oculaires) et deux tubes extérieurs plus petits, tournés
## vers l'extérieur pour élargir le champ.
func _build_gpnvg(parent: Node3D) -> void:
	_box(parent, Vector3(0.15, 0.034, 0.036), Vector3.ZERO, _m_weapon)
	# Bouton de mise en marche et molettes de réglage sur le pont.
	_box(parent, Vector3(0.022, 0.01, 0.016), Vector3(0.0, 0.021, 0.004), _m_dark)
	for side: float in [-1.0, 1.0]:
		var knob := _cylinder(parent, 0.008, 0.012, Vector3(0.05 * side, 0.02, 0.008), _m_dark)
		knob.rotation.z = PI / 2.0
		# Tube central (oculaire derrière, objectif devant).
		_gpnvg_tube(parent, Vector3(0.03 * side, -0.033, -0.012), 0.0, 0.019, 0.1, true)
		# Tube extérieur, plus court, tourné de 30° vers l'extérieur.
		_gpnvg_tube(parent, Vector3(0.071 * side, -0.026, -0.02), deg_to_rad(-30.0) * side, 0.016, 0.075, false)


## Un tube de GPNVG-18 centré en `at`, tourné de `yaw` autour de la
## verticale, objectif vers -Z ; avec un oculaire à l'arrière si `eyepiece`.
func _gpnvg_tube(parent: Node3D, at: Vector3, yaw: float, radius: float, length: float, eyepiece: bool) -> void:
	var holder := _pivot(parent, at, "NvgTube")
	holder.rotation.y = yaw
	var tube := _cylinder(holder, radius, length, Vector3.ZERO, _m_weapon)
	tube.rotation.x = PI / 2.0
	var ring := _cylinder(holder, radius + 0.002, 0.012, Vector3(0.0, 0.0, -length * 0.5 + 0.004), _m_gear)
	ring.rotation.x = PI / 2.0
	var lens := _cylinder(holder, radius - 0.004, 0.005, Vector3(0.0, 0.0, -length * 0.5 - 0.003), _m_lens)
	lens.rotation.x = PI / 2.0
	if eyepiece:
		var eye := _cylinder(holder, radius - 0.003, 0.02, Vector3(0.0, 0.0, length * 0.5 + 0.008), _m_dark)
		eye.rotation.x = PI / 2.0


## Affiche les jumelles abaissées ou relevées selon `nvg_lowered`.
func _show_nvg() -> void:
	if _head == null or not is_instance_valid(_head):
		return
	var raised := _head.find_child("NvgRaised", true, false) as Node3D
	var lowered := _head.find_child("NvgLowered", true, false) as Node3D
	if raised and lowered:
		raised.visible = not nvg_lowered
		lowered.visible = nvg_lowered


## Coque du casque : ellipsoïde de centre et rayons donnés, épaisseur de la
## doublure (part du rayon), et nombre d'anneaux et de secteurs du maillage.
const HELMET_CENTER := Vector3(0.0, 0.19, 0.005)
const HELMET_RADII := Vector3(0.145, 0.148, 0.158)
const HELMET_INNER := 0.9
const HELMET_RINGS := 6
const HELMET_SEGMENTS := 20

static var _helmet_cache: ArrayMesh


## Angle (depuis le sommet) du bord de la coque dans la direction `phi`
## (0 : avant, ±π/2 : côtés, π : arrière) : au ras des sourcils devant,
## découpé au-dessus des oreilles, plus bas sur la nuque.
static func _helmet_edge(phi: float) -> float:
	return 1.67 - 0.17 * cos(phi) - 0.38 * exp(-pow((absf(wrapf(phi, -PI, PI)) - PI / 2.0) / 0.5, 2.0))


static func _helmet_point(theta: float, phi: float, factor: float = 1.0) -> Vector3:
	var direction := Vector3(sin(theta) * sin(phi), cos(theta), -sin(theta) * cos(phi))
	return HELMET_CENTER + HELMET_RADII * factor * direction


static func _helmet_normal(theta: float, phi: float) -> Vector3:
	var direction := Vector3(sin(theta) * sin(phi), cos(theta), -sin(theta) * cos(phi))
	return (direction / HELMET_RADII).normalized()


## Maillage de la coque (partagé par tous les modèles) : surface extérieure,
## bordure (épaisseur au bord) et doublure intérieure.
static func _helmet_mesh() -> ArrayMesh:
	if _helmet_cache:
		return _helmet_cache
	var outer := SurfaceTool.new()
	var trim := SurfaceTool.new()
	var liner := SurfaceTool.new()
	for tool: SurfaceTool in [outer, trim, liner]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in HELMET_SEGMENTS:
		var phis: Array[float] = [-PI + TAU * j / HELMET_SEGMENTS, -PI + TAU * (j + 1) / HELMET_SEGMENTS]
		var edges: Array[float] = [_helmet_edge(phis[0]), _helmet_edge(phis[1])]
		for i in HELMET_RINGS:
			var t0 := float(i) / HELMET_RINGS
			var t1 := float(i + 1) / HELMET_RINGS
			var angles := [[t0 * edges[0], phis[0]], [t1 * edges[0], phis[0]], [t1 * edges[1], phis[1]], [t0 * edges[1], phis[1]]]
			var points: Array[Vector3] = []
			var inner: Array[Vector3] = []
			var normals: Array[Vector3] = []
			var inward: Array[Vector3] = []
			for a: Array in angles:
				points.append(_helmet_point(a[0], a[1]))
				inner.append(_helmet_point(a[0], a[1], HELMET_INNER))
				normals.append(_helmet_normal(a[0], a[1]))
				inward.append(-_helmet_normal(a[0], a[1]))
			_add_quad(outer, points, normals)
			_add_quad(liner, inner, inward)
		# Bordure : du bord extérieur au bord intérieur, tournée vers le bas.
		var rim: Array[Vector3] = [_helmet_point(edges[0], phis[0]), _helmet_point(edges[0], phis[0], HELMET_INNER),
				_helmet_point(edges[1], phis[1], HELMET_INNER), _helmet_point(edges[1], phis[1])]
		var down: Array[Vector3] = []
		for k in 2:
			var along := (_helmet_point(edges[k] + 0.02, phis[k]) - _helmet_point(edges[k], phis[k])).normalized()
			down.append(along)
		_add_quad(trim, rim, [down[0], down[0], down[1], down[1]] as Array[Vector3])
	var mesh := ArrayMesh.new()
	for tool: SurfaceTool in [outer, trim, liner]:
		tool.commit(mesh)
	_helmet_cache = mesh
	return mesh


## Quadrilatère (deux triangles) dont les faces avant regardent du côté des
## normales données (Godot : faces avant dans le sens horaire). Ombrage
## plat : chaque triangle prend sa propre normale (style low poly).
static func _add_quad(tool: SurfaceTool, points: Array[Vector3], normals: Array[Vector3]) -> void:
	for triangle: Array in [[0, 1, 2], [0, 2, 3]]:
		var a := points[triangle[0]]
		var face := (points[triangle[1]] - a).cross(points[triangle[2]] - a)
		if face.length_squared() < 1e-14:
			continue
		var reference := normals[triangle[0]] + normals[triangle[1]] + normals[triangle[2]]
		var order: Array = triangle if face.dot(reference) < 0.0 else [triangle[0], triangle[2], triangle[1]]
		var flat := face.normalized() * (1.0 if face.dot(reference) > 0.0 else -1.0)
		for k: int in order:
			tool.set_normal(flat)
			tool.add_vertex(points[k])


## Repère posé sur la coque en (`theta`, `phi`), décollé de `lift` : Y selon
## la normale, -Z vers le bas de la coque (`along_meridian`) ou dans le sens
## de `phi` croissant.
static func _shell_frame(theta: float, phi: float, lift: float, along_meridian: bool = true) -> Transform3D:
	var normal := _helmet_normal(theta, phi)
	var next := _helmet_point(theta + 0.01, phi) if along_meridian else _helmet_point(theta, phi + 0.01)
	var tangent := next - _helmet_point(theta, phi)
	tangent = (tangent - normal * tangent.dot(normal)).normalized()
	return Transform3D(Basis.looking_at(tangent, normal), _helmet_point(theta, phi) + normal * lift)


## Pièce plate posée sur la coque.
func _shell_box(size: Vector3, theta: float, phi: float, lift: float, material: Material, along_meridian: bool = true) -> MeshInstance3D:
	var piece := _box(_head, size, Vector3.ZERO, material)
	piece.transform = _shell_frame(theta, phi, lift + size.y * 0.5, along_meridian)
	return piece


## Bande qui suit la coque à hauteur `theta`, de `from` à `to` (en `phi`), en
## `segments` morceaux ; `notched` : crans d'un rail.
func _shell_band(theta: float, from: float, to: float, width: float, thickness: float, lift: float, material: Material, segments: int, notched: bool = false) -> void:
	for i in segments:
		var a := lerpf(from, to, float(i) / segments)
		var b := lerpf(from, to, float(i + 1) / segments)
		var length := _helmet_point(theta, a).distance_to(_helmet_point(theta, b))
		_shell_box(Vector3(width, thickness, length * 1.08), theta, (a + b) * 0.5, lift, material, false)
		if notched:
			_shell_box(Vector3(width * 1.1, thickness * 0.4, length * 0.3), theta, (a + b) * 0.5, lift + thickness * 0.8, material, false)


## Sangle plate de `from` à `to` (repère de la tête).
func _strap(from: Vector3, to: Vector3, width: float, thickness: float, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var strap := _box(parent if parent else _head, Vector3(width, thickness, from.distance_to(to)), Vector3.ZERO, material)
	var direction := (to - from).normalized()
	var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	strap.transform = Transform3D(Basis.looking_at(direction, up), (from + to) * 0.5)
	return strap


func _build_rifle_and_arms() -> void:
	var rifle := _pivot(_torso, Vector3(0.07, 0.31, -0.24), "Rifle")
	rifle.rotation = Vector3(deg_to_rad(-22.0), deg_to_rad(16.0), 0.0)
	_rifle = rifle
	_rifle_hold = rifle.transform
	# À la bretelle : pendue sur le flanc droit, canon vers le bas et un peu
	# vers l'avant, crosse sous l'aisselle.
	_rifle_slung = Transform3D(Basis.from_euler(Vector3(-PI / 2.0 + 0.25, 0.0, 0.1)), Vector3(0.28, 0.2, 0.08))
	_butt_keys = [
		Transform3D(Basis.from_euler(Vector3(0.6, PI - 0.5, 0.0)), Vector3(0.22, 0.32, 0.05)),
		Transform3D(Basis.from_euler(Vector3(-0.25, PI, 0.0)), Vector3(0.08, 0.6, -0.25)),
		Transform3D(Basis.from_euler(Vector3(-0.5, PI, 0.0)), Vector3(0.06, 0.66, -0.2)),
	]
	# Canon vers la gauche, légèrement relevé : l'arme barre la poitrine.
	_rifle_shove_chamber = Transform3D(Basis.from_euler(Vector3(0.3, PI / 2.0, 0.0)), Vector3(0.14, 0.4, -0.2))
	_rifle_shove_push = Transform3D(Basis.from_euler(Vector3(0.3, PI / 2.0, 0.0)), Vector3(0.14, 0.48, -0.5))
	_rifle_block = Transform3D(Basis.from_euler(Vector3(0.15, PI / 2.0, 0.0)), Vector3(0.16, 0.66, -0.34))
	_rifle_sling_mid = Transform3D(Basis.from_euler(Vector3(-PI / 2.0 + 0.45, 0.35, 0.0)), Vector3(0.16, 0.24, -0.24))
	var primary := (&"carbine" if _guard_look.is_empty() else &"rifle") if outfit == null else outfit.primary
	var drawn := _sidearm_built and outfit != null and outfit.secondary != &"none"
	_pump = null
	_tube_fed = false
	_lamp = null
	var muzzle := _build_weapon(rifle, outfit.secondary if drawn else primary)
	if not drawn:
		_build_launcher(rifle, primary)
		_build_thermal_scope(rifle, primary)
	var pump := _pump
	var tube_fed := _tube_fed
	_left_grip = PISTOL_LEFT_GRIP if drawn else (MGL_LEFT_GRIP if primary == &"mgl" else LEFT_GRIP)
	if drawn:
		# Arme principale pendue à sa bretelle 3 points, sur le flanc droit,
		# canon vers le bas : là où l'a laissée le geste de la bretelle.
		var back := _pivot(_torso, Vector3.ZERO, "SlungPrimary")
		back.transform = _rifle_slung
		var magazine := _rifle_mag
		_build_weapon(back, primary)
		_build_launcher(back, primary)
		_build_thermal_scope(back, primary)
		back.name = "SlungPrimary"
		_rifle_mag = magazine
		_pump = pump
		_tube_fed = tube_fed
	# Flash de bouche (discret : arme à silencieux).
	var flash_material := StandardMaterial3D.new()
	flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_material.albedo_color = Color(1.0, 0.8, 0.35)
	_flash = _pivot(rifle, Vector3(0.0, 0.045, muzzle), "MuzzleFlash")
	var flash := _sphere(_flash, 0.045, Vector3.ZERO, flash_material)
	flash.scale = Vector3(1.0, 1.0, 1.8)
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.visible = false

	# Positions de l'arme (repère du torse). Épaulée : crosse à l'épaule,
	# viseur à hauteur d'œil, dans l'axe malgré la rotation du buste.
	_rifle_aim = Transform3D(Basis.from_euler(Vector3(0.0, -AIM_TWIST, 0.0)), Vector3(0.1, 0.52, -0.2))
	# Couché : définie dans le repère de l'unité puis ramenée dans celui du torse.
	var prone_torso := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), PRONE_BODY_POS) \
			* Transform3D(Basis(Vector3.RIGHT, PRONE_CHEST), Vector3(0.0, HIP_HEIGHT, 0.0))
	_rifle_prone = prone_torso.affine_inverse() * Transform3D(Basis.from_euler(Vector3(0.03, 0.15, 0.0)), Vector3(0.12, 0.3, -0.82))
	# Au sol après une chute, sur le côté droit (sur le dos, puis à plat ventre).
	_rifle_dropped = Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0.2, PI / 2.0)), Vector3(0.5, 0.3, 0.2))
	_rifle_dropped_prone = Transform3D(Basis.from_euler(Vector3(PI / 2.0, -0.2, -PI / 2.0)), Vector3(0.5, 0.6, -0.12))
	_rifle_base = _rifle_hold

	_build_arm(-1.0)
	_build_arm(1.0)
	# Poses des bras, résolues par IK deux os à partir de la position des mains
	# (repère du torse) : [main gauche, main droite].
	_arm_poses.resize(ArmPose.size())
	_arm_poses[ArmPose.RIFLE] = _solve_arms(rifle.transform * _left_grip, rifle.transform * RIGHT_GRIP)
	_arm_poses[ArmPose.REACH] = _solve_arms(Vector3(-0.2, 0.5, -0.42), Vector3(0.2, 0.5, -0.42))
	_arm_poses[ArmPose.PUSH] = _solve_arms(Vector3(-0.22, 0.05, -0.25), Vector3(0.22, 0.05, -0.25))
	# Main gauche qui saisit la cible, main droite qui frappe vers l'avant.
	_arm_poses[ArmPose.STRIKE] = _solve_arms(Vector3(-0.1, 0.42, -0.38), Vector3(0.08, 0.45, -0.56))
	# Bras relâchés au sol, sur le dos (le sol est vers +Z du torse) ou à plat
	# ventre (vers -Z).
	_arm_poses[ArmPose.FREE] = _solve_arms(Vector3(-FREE_HAND.x, FREE_HAND.y, FREE_HAND.z), FREE_HAND)
	_arm_poses[ArmPose.LIMP] = _solve_arms(Vector3(-0.6, 0.62, 0.2), Vector3(0.58, 0.2, 0.2))
	_arm_poses[ArmPose.LIMP_PRONE] = _solve_arms(Vector3(-0.55, 0.75, -0.12), Vector3(0.55, 0.3, -0.12))
	for i in _arm_joints.size():
		_arm_joints[i].quaternion = _arm_poses[ArmPose.RIFLE][i]


## Arme `kind` seule, en décor (râtelier du hangar) : la même géométrie que
## celle des opérateurs, canon vers -Z, dessus vers +Y, poignée à
## l'origine.
static func weapon_prop(kind: StringName) -> Node3D:
	var builder := SoldierModel.new()
	builder._m_weapon = builder._mat(builder.weapon_color, 0.45, 0.6)
	builder._m_gear = builder._mat(Color(0.16, 0.17, 0.14), 0.75)
	builder._m_lens = builder._mat(Color(0.1, 0.5, 0.3), 0.15, 0.8)
	builder._m_steel = builder._mat(Color(0.72, 0.74, 0.78), 0.25, 0.9)
	builder._m_dark = builder._mat(Color(0.05, 0.05, 0.05), 0.7)
	var rifle := Node3D.new()
	builder._build_weapon(rifle, kind)
	rifle.name = String(kind).to_pascal_case()
	builder.free()
	return rifle


## Géométrie de l'arme principale `kind` (`GearCatalog.PRIMARY`) dans le
## repère `rifle` : poignée et garde-main aux mêmes endroits pour toutes, pour
## les mains. Renvoie la position (z) de la bouche du canon.
func _build_weapon(rifle: Node3D, kind: StringName) -> float:
	rifle.name = "Rifle"
	var grip := _part(rifle, Vector3(0.035, 0.10, 0.045), Vector3(0.0, -0.045, 0.04), _m_weapon)
	grip.rotation.x = deg_to_rad(18.0)
	match kind:
		&"hk45":
			return _build_hk45(rifle)
		&"pistol", &"machine_pistol":
			# Tenue à deux mains : la poignée sert de repère, comme pour les fusils.
			var long := kind == &"machine_pistol"
			_part(rifle, Vector3(0.032, 0.05, 0.2 if long else 0.17), Vector3(0.0, 0.03, -0.05), _m_weapon)
			_rifle_mag = _part(rifle, Vector3(0.024, 0.2 if long else 0.08, 0.035), Vector3(0.0, -0.08 if long else -0.05, 0.04), _m_weapon)
			_rifle_mag.rotation.x = deg_to_rad(18.0)
			if long:
				return -0.17
			var can := _tube(rifle, 0.017, 0.14, Vector3(0.0, 0.035, -0.21), _m_weapon)
			can.rotation.x = PI / 2.0
			return -0.28
		&"smg":
			_part(rifle, Vector3(0.045, 0.085, 0.26), Vector3(0.0, 0.04, -0.04), _m_weapon)
			for side: float in [-1.0, 1.0]:
				_part(rifle, Vector3(0.012, 0.012, 0.18), Vector3(0.015 * side, 0.05, 0.16), _m_weapon)
			_part(rifle, Vector3(0.045, 0.08, 0.02), Vector3(0.0, 0.03, 0.25), _m_gear)
			_rifle_mag = _part(rifle, Vector3(0.028, 0.15, 0.045), Vector3(0.0, -0.07, -0.12), _m_weapon)
			_rifle_mag.rotation.x = -0.25
			# Silencieux intégré, qui sert de garde-main.
			var body := _tube(rifle, 0.027, 0.34, Vector3(0.0, 0.045, -0.33), _m_weapon)
			body.rotation.x = PI / 2.0
			_part(rifle, Vector3(0.035, 0.04, 0.06), Vector3(0.0, 0.11, -0.04), _m_weapon)
			_part(rifle, Vector3(0.025, 0.025, 0.005), Vector3(0.0, 0.112, -0.072), _m_lens)
			return -0.52
		&"dmr":
			_part(rifle, Vector3(0.048, 0.085, 0.32), Vector3(0.0, 0.04, -0.05), _m_weapon)
			_part(rifle, Vector3(0.045, 0.09, 0.24), Vector3(0.0, 0.03, 0.2), _m_weapon)
			_part(rifle, Vector3(0.04, 0.03, 0.12), Vector3(0.0, 0.085, 0.17), _m_weapon)
			_part(rifle, Vector3(0.05, 0.11, 0.03), Vector3(0.0, 0.02, 0.33), _m_gear)
			_rifle_mag = _part(rifle, Vector3(0.03, 0.1, 0.065), Vector3(0.0, -0.055, -0.09), _m_weapon)
			_rifle_mag.rotation.x = deg_to_rad(-8.0)
			_part(rifle, Vector3(0.052, 0.065, 0.42), Vector3(0.0, 0.045, -0.41), _m_gear)
			var barrel := _tube(rifle, 0.011, 0.24, Vector3(0.0, 0.045, -0.74), _m_weapon)
			barrel.rotation.x = PI / 2.0
			var brake := _tube(rifle, 0.017, 0.06, Vector3(0.0, 0.045, -0.86), _m_weapon)
			brake.rotation.x = PI / 2.0
			# Lunette et ses colliers.
			var scope := _tube(rifle, 0.024, 0.26, Vector3(0.0, 0.13, -0.07), _m_weapon)
			scope.name = "Scope"
			scope.rotation.x = PI / 2.0
			var bell := _tube(rifle, 0.032, 0.05, Vector3(0.0, 0.13, -0.21), _m_weapon)
			bell.rotation.x = PI / 2.0
			var lens := _tube(rifle, 0.027, 0.005, Vector3(0.0, 0.13, -0.237), _m_lens)
			lens.rotation.x = PI / 2.0
			for z: float in [-0.13, 0.0]:
				_part(rifle, Vector3(0.03, 0.05, 0.02), Vector3(0.0, 0.095, z), _m_weapon)
			# Bipied replié.
			for side: float in [-1.0, 1.0]:
				_part(rifle, Vector3(0.01, 0.01, 0.18), Vector3(0.016 * side, 0.0, -0.5), _m_weapon)
			return -0.89
		&"shotgun":
			_part(rifle, Vector3(0.05, 0.09, 0.26), Vector3(0.0, 0.04, -0.03), _m_weapon)
			_part(rifle, Vector3(0.04, 0.08, 0.22), Vector3(0.0, 0.03, 0.19), _m_weapon)
			_part(rifle, Vector3(0.05, 0.11, 0.03), Vector3(0.0, 0.02, 0.31), _m_gear)
			_rifle_mag = _part(rifle, Vector3(0.035, 0.13, 0.07), Vector3(0.0, -0.07, -0.08), _m_weapon)
			var barrel := _tube(rifle, 0.018, 0.45, Vector3(0.0, 0.06, -0.38), _m_weapon)
			barrel.rotation.x = PI / 2.0
			_part(rifle, Vector3(0.055, 0.06, 0.18), Vector3(0.0, 0.025, -0.34), _m_gear)
			_part(rifle, Vector3(0.012, 0.02, 0.012), Vector3(0.0, 0.085, -0.58), _m_weapon)
			_part(rifle, Vector3(0.03, 0.025, 0.015), Vector3(0.0, 0.1, 0.0), _m_weapon)
			return -0.61
	match kind:
		&"pump_shotgun":
			return _build_pump_shotgun(rifle)
		&"famas":
			return _build_famas(rifle)
		&"scar_l", &"scar_h":
			return _build_scar(rifle, kind == &"scar_h")
		&"hk417":
			return _build_hk417(rifle)
		&"m249":
			return _build_m249(rifle)
		&"hecate":
			return _build_hecate(rifle)
		&"mgl":
			return _build_mgl(rifle)
	if kind == &"rifle":
		# Fusil d'assaut des ennemis : crosse et garde-main en bois, chargeur
		# courbe, frein de bouche, sans optique.
		var wood := _mat(Color(0.36, 0.2, 0.1), 0.7)
		_part(rifle, Vector3(0.045, 0.075, 0.3), Vector3(0.0, 0.04, -0.05), _m_weapon)
		var stock := _part(rifle, Vector3(0.038, 0.08, 0.24), Vector3(0.0, 0.0, 0.2), wood)
		stock.rotation.x = deg_to_rad(-6.0)
		_part(rifle, Vector3(0.05, 0.065, 0.24), Vector3(0.0, 0.035, -0.33), wood)
		var curved := _pivot(rifle, Vector3(0.0, -0.01, -0.09), "Magazine")
		for i in 3:
			var piece := _part(curved, Vector3(0.028, 0.065, 0.055), Vector3(0.0, -0.03 - 0.055 * i, -0.012 * i * i), _m_weapon)
			piece.rotation.x = -0.2 * i
		_rifle_mag = curved
		var gas := _tube(rifle, 0.012, 0.22, Vector3(0.0, 0.075, -0.36), _m_weapon)
		gas.rotation.x = PI / 2.0
		var muzzle := _tube(rifle, 0.012, 0.22, Vector3(0.0, 0.04, -0.56), _m_weapon)
		muzzle.rotation.x = PI / 2.0
		var brake := _tube(rifle, 0.017, 0.05, Vector3(0.0, 0.04, -0.68), _m_weapon)
		brake.rotation.x = PI / 2.0
		_part(rifle, Vector3(0.01, 0.04, 0.012), Vector3(0.0, 0.07, -0.64), _m_weapon)
		return -0.71
	# Carabine à silencieux.
	_part(rifle, Vector3(0.045, 0.08, 0.30), Vector3(0.0, 0.04, -0.05), _m_weapon)      # boîtier
	_part(rifle, Vector3(0.04, 0.065, 0.20), Vector3(0.0, 0.035, 0.19), _m_weapon)     # crosse
	_part(rifle, Vector3(0.045, 0.10, 0.03), Vector3(0.0, 0.02, 0.30), _m_gear)        # plaque de couche
	var mag := _part(rifle, Vector3(0.03, 0.17, 0.06), Vector3(0.0, -0.08, -0.09), _m_weapon)
	mag.rotation.x = deg_to_rad(-12.0)
	_rifle_mag = mag
	_part(rifle, Vector3(0.05, 0.06, 0.27), Vector3(0.0, 0.045, -0.335), _m_gear)      # garde-main
	_part(rifle, Vector3(0.025, 0.07, 0.035), Vector3(0.0, -0.01, -0.36), _m_weapon)   # poignée avant
	var barrel := _tube(rifle, 0.012, 0.12, Vector3(0.0, 0.045, -0.52), _m_weapon)
	barrel.rotation.x = PI / 2.0
	var suppressor := _tube(rifle, 0.023, 0.19, Vector3(0.0, 0.045, -0.65), _m_weapon)
	suppressor.rotation.x = PI / 2.0
	# Viseur point rouge et lampe.
	_part(rifle, Vector3(0.04, 0.05, 0.08), Vector3(0.0, 0.115, -0.05), _m_weapon)
	_part(rifle, Vector3(0.03, 0.03, 0.005), Vector3(0.0, 0.118, -0.092), _m_lens)
	_part(rifle, Vector3(0.03, 0.03, 0.09), Vector3(0.042, 0.05, -0.40), _m_weapon)
	return -0.77


## Lance-grenades M320 sous le garde-main de `primary`, si l'opérateur
## emporte des obus de 40 mm et que l'arme l'accepte
## (`GearCatalog.LAUNCHER_RIFLES`) : tube court, culasse et pontet. La main
## gauche tient le tube.
func _build_launcher(rifle: Node3D, primary: StringName) -> void:
	if outfit == null or not GearCatalog.carries_launcher(outfit) or not primary in GearCatalog.LAUNCHER_RIFLES:
		return
	var launcher := _pivot(rifle, Vector3(0.0, -0.035, -0.37), "Launcher")
	_barrel(launcher, 0.024, 0.25, Vector3.ZERO, _m_weapon)
	_barrel(launcher, 0.017, 0.006, Vector3(0.0, 0.0, -0.126), _m_lens)
	_part(launcher, Vector3(0.05, 0.05, 0.1), Vector3(0.0, 0.005, 0.15), _m_weapon)
	_part(launcher, Vector3(0.012, 0.035, 0.05), Vector3(0.0, -0.035, 0.17), _m_weapon)
	# Rail de fixation sous le garde-main.
	_part(launcher, Vector3(0.03, 0.02, 0.2), Vector3(0.0, 0.03, 0.02), _m_gear)


## HK45 : pistolet .45 plus massif, long silencieux, lampe tactique sous le
## canon (`_lamp`, allumée par `lamp_on`).
func _build_hk45(rifle: Node3D) -> float:
	_part(rifle, Vector3(0.036, 0.055, 0.19), Vector3(0.0, 0.03, -0.06), _m_weapon)
	_rifle_mag = _part(rifle, Vector3(0.026, 0.09, 0.038), Vector3(0.0, -0.055, 0.04), _m_weapon)
	_rifle_mag.rotation.x = deg_to_rad(18.0)
	# Pontet.
	_part(rifle, Vector3(0.01, 0.012, 0.05), Vector3(0.0, -0.025, -0.01), _m_weapon)
	_barrel(rifle, 0.02, 0.17, Vector3(0.0, 0.035, -0.24), _m_weapon)
	# Lampe : corps, verre, et la lumière elle-même.
	_part(rifle, Vector3(0.032, 0.03, 0.07), Vector3(0.0, -0.012, -0.12), _m_weapon)
	_part(rifle, Vector3(0.026, 0.024, 0.004), Vector3(0.0, -0.012, -0.157), _m_lens)
	_lamp = SpotLight3D.new()
	_lamp.name = "Lamp"
	_lamp.position = Vector3(0.0, -0.012, -0.16)
	_lamp.light_color = Color(1.0, 0.97, 0.88)
	_lamp.light_energy = 6.0
	_lamp.spot_range = 14.0
	_lamp.spot_angle = 16.0
	_lamp.spot_attenuation = 0.6
	_lamp.shadow_enabled = true
	_lamp.visible = lamp_on
	rifle.add_child(_lamp)
	return -0.33


## Lunette thermique sur le dessus de l'arme principale, si l'opérateur en
## a une : boîtier carré, objectif au germanium (sombre) et œilleton. Sur
## l'arme qui a déjà une lunette, elle se monte devant (clip-on).
func _build_thermal_scope(rifle: Node3D, primary: StringName) -> void:
	if outfit == null or not outfit.thermal_scope or primary == &"none":
		return
	var front := primary in [&"dmr", &"hecate", &"hk417", &"mgl"]
	var scope := _pivot(rifle, Vector3(0.0, 0.135, -0.33 if front else -0.08), "ThermalScope")
	_part(scope, Vector3(0.055, 0.06, 0.13), Vector3.ZERO, _m_weapon)
	_barrel(scope, 0.03, 0.04, Vector3(0.0, 0.0, -0.085), _m_weapon)
	_barrel(scope, 0.026, 0.005, Vector3(0.0, 0.0, -0.106), _m_lens)
	if not front:
		_barrel(scope, 0.018, 0.04, Vector3(0.0, 0.005, 0.085), _m_gear)
	# Pied de fixation sur le rail.
	_part(scope, Vector3(0.035, 0.03, 0.06), Vector3(0.0, -0.04, 0.0), _m_weapon)


## Cylindre couché le long du canon (axe Z de l'arme), à six pans.
func _barrel(rifle: Node3D, radius: float, length: float, at: Vector3, material: Material) -> MeshInstance3D:
	var tube := _tube(rifle, radius, length, at, material)
	tube.rotation.x = PI / 2.0
	return tube


## Tube d'arme (canon, silencieux, lunette) : cylindre à six pans, facture
## low poly.
func _tube(parent: Node3D, radius: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	return _mesh(parent, LowPoly.frustum(radius, radius, height, 6), at, material)


## Pièce d'arme (carcasse, crosse, chargeur, garde-main) : bloc aux arêtes
## finement chanfreinées ; trop mince (dents de rail, verres, fentes),
## une simple boîte.
func _part(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var thinnest := minf(size.x, minf(size.y, size.z))
	if thinnest < 0.01:
		return _box(parent, size, at, material)
	return _mesh(parent, LowPoly.block(size, clampf(thinnest * 0.2, 0.0015, 0.008)), at, material)


## Fusil à pompe : crosse et garde-main noirs, long canon, magasin tubulaire
## dessous, garde-main mobile (`_pump`) que la main gauche manœuvre après
## chaque tir.
func _build_pump_shotgun(rifle: Node3D) -> float:
	var furniture := _mat(Color(0.12, 0.12, 0.11), 0.85)
	_part(rifle, Vector3(0.048, 0.085, 0.22), Vector3(0.0, 0.045, -0.06), _m_weapon)
	var stock := _part(rifle, Vector3(0.04, 0.085, 0.26), Vector3(0.0, 0.015, 0.18), furniture)
	stock.rotation.x = deg_to_rad(-7.0)
	_part(rifle, Vector3(0.045, 0.1, 0.03), Vector3(0.0, 0.0, 0.32), _m_gear)
	# Pontet et fenêtre d'éjection.
	_part(rifle, Vector3(0.012, 0.03, 0.07), Vector3(0.0, -0.01, 0.0), _m_weapon)
	_part(rifle, Vector3(0.002, 0.025, 0.06), Vector3(0.025, 0.06, -0.08), _m_lens)
	_barrel(rifle, 0.016, 0.56, Vector3(0.0, 0.065, -0.45), _m_weapon)
	var tube := _barrel(rifle, 0.014, 0.44, Vector3(0.0, 0.028, -0.39), _m_weapon)
	tube.name = "TubeMagazine"
	_part(rifle, Vector3(0.03, 0.05, 0.02), Vector3(0.0, 0.045, -0.62), _m_weapon)
	# Guidon.
	_part(rifle, Vector3(0.006, 0.014, 0.006), Vector3(0.0, 0.086, -0.71), _m_lens)
	# Garde-main mobile, sur le magasin, sous la main gauche.
	_pump = _pivot(rifle, Vector3(0.0, 0.03, LEFT_GRIP.z), "Pump")
	_pump_rest = _pump.position
	var grip := _part(_pump, Vector3(0.05, 0.05, 0.17), Vector3.ZERO, furniture)
	grip.name = "PumpGrip"
	for i in 4:
		_part(_pump, Vector3(0.052, 0.006, 0.012), Vector3(0.0, -0.012, -0.06 + 0.04 * i), _m_weapon)
	# Porte de chargement sous le boîtier : c'est là que glissent les cartouches.
	_rifle_mag = _part(rifle, Vector3(0.026, 0.012, 0.07), Vector3(0.0, 0.0, -0.08), _m_weapon)
	_tube_fed = true
	return -0.73


## Recul (m) du garde-main du fusil à pompe, `since` secondes après le tir.
static func pump_offset(since: float) -> float:
	var t := (since - PUMP_DELAY) / PUMP_TIME
	if t <= 0.0 or t >= 1.0:
		return 0.0
	return PUMP_TRAVEL * sin(PI * t)


## Vrai si l'arme en main est un fusil à pompe.
func has_pump() -> bool:
	return _pump != null


## Vrai pendant qu'il manœuvre la pompe.
func is_pumping() -> bool:
	return _pump != null and pump_offset(_shot_time) > 0.0


## FAMAS : bullpup, chargeur derrière la poignée, longue poignée de
## transport sur le dessus, bipied replié, canon court.
func _build_famas(rifle: Node3D) -> float:
	_part(rifle, Vector3(0.05, 0.09, 0.62), Vector3(0.0, 0.035, -0.02), _m_weapon)
	_part(rifle, Vector3(0.052, 0.12, 0.05), Vector3(0.0, 0.02, 0.3), _m_gear)
	_part(rifle, Vector3(0.046, 0.06, 0.12), Vector3(0.0, -0.03, 0.24), _m_weapon)
	_part(rifle, Vector3(0.048, 0.03, 0.26), Vector3(0.0, -0.025, -0.2), _m_weapon)
	# Poignée de transport : deux montants et la barre.
	_part(rifle, Vector3(0.02, 0.02, 0.44), Vector3(0.0, 0.135, -0.06), _m_weapon)
	_part(rifle, Vector3(0.02, 0.06, 0.03), Vector3(0.0, 0.1, -0.27), _m_weapon)
	_part(rifle, Vector3(0.02, 0.06, 0.03), Vector3(0.0, 0.1, 0.14), _m_weapon)
	_rifle_mag = _part(rifle, Vector3(0.026, 0.14, 0.05), Vector3(0.0, -0.06, 0.13), _m_weapon)
	_rifle_mag.rotation.x = deg_to_rad(-6.0)
	_barrel(rifle, 0.011, 0.16, Vector3(0.0, 0.045, -0.41), _m_weapon)
	_barrel(rifle, 0.016, 0.05, Vector3(0.0, 0.045, -0.5), _m_weapon)
	for side: float in [-1.0, 1.0]:
		var leg := _part(rifle, Vector3(0.008, 0.008, 0.2), Vector3(0.03 * side, 0.03, -0.3), _m_weapon)
		leg.rotation.y = 0.05 * side
	return -0.53


## FN SCAR : boîtier supérieur à long rail, crosse repliable réglable,
## garde-main à rails, silencieux, couleur sable. Le SCAR-H (7,62 mm) a un
## chargeur droit plus gros et un canon plus long.
func _build_scar(rifle: Node3D, heavy: bool) -> float:
	var tan := _mat(Color(0.55, 0.47, 0.33), 0.75)
	var front := -0.44 if heavy else -0.4
	_part(rifle, Vector3(0.05, 0.07, 0.62 + (0.04 if heavy else 0.0)), Vector3(0.0, 0.055, -0.13 - (0.02 if heavy else 0.0)), tan)
	_part(rifle, Vector3(0.024, 0.012, 0.56), Vector3(0.0, 0.096, -0.12), _m_weapon)
	_part(rifle, Vector3(0.044, 0.05, 0.16), Vector3(0.0, 0.0, -0.06), _m_weapon)
	_part(rifle, Vector3(0.04, 0.05, 0.2), Vector3(0.0, 0.0, front + 0.12), tan)
	# Crosse : armature, appui-joue et plaque de couche.
	_part(rifle, Vector3(0.036, 0.04, 0.24), Vector3(0.0, 0.04, 0.17), tan)
	_part(rifle, Vector3(0.036, 0.035, 0.1), Vector3(0.0, 0.08, 0.22), tan)
	_part(rifle, Vector3(0.04, 0.11, 0.03), Vector3(0.0, 0.03, 0.3), _m_weapon)
	if heavy:
		_rifle_mag = _part(rifle, Vector3(0.032, 0.13, 0.075), Vector3(0.0, -0.08, -0.08), _m_weapon)
		_rifle_mag.rotation.x = deg_to_rad(-4.0)
	else:
		_rifle_mag = _part(rifle, Vector3(0.028, 0.15, 0.06), Vector3(0.0, -0.08, -0.08), _m_weapon)
		_rifle_mag.rotation.x = deg_to_rad(-14.0)
	_part(rifle, Vector3(0.025, 0.07, 0.035), Vector3(0.0, -0.05, front + 0.06), _m_weapon)
	# Viseur holographique.
	_part(rifle, Vector3(0.04, 0.045, 0.07), Vector3(0.0, 0.124, -0.05), _m_weapon)
	_part(rifle, Vector3(0.032, 0.03, 0.005), Vector3(0.0, 0.128, -0.087), _m_lens)
	_barrel(rifle, 0.012, 0.08, Vector3(0.0, 0.05, front - 0.04), _m_weapon)
	var length := 0.2 if heavy else 0.17
	_barrel(rifle, 0.024 if heavy else 0.021, length, Vector3(0.0, 0.05, front - 0.08 - length * 0.5), _m_weapon)
	return front - 0.1 - length


## Lance-grenades multiple MGL (Milkor M32A1, teinte sable des Marines),
## relevé sur la vue de profil des références (`CommandoAsset/weapons/mgl`)
## à l'échelle des autres armes : tube court à bouche épaisse, garde-main à
## quatre rails et poignée verticale, barillet de six obus de 40 mm à lobes
## entre ses deux flasques, tige supérieure qui relie les flasques à la
## carcasse arrière, rail et viseur à réflexion (M2) au-dessus du barillet,
## carcasse arrière avec pontet et poignée pistolet, tube de crosse et crosse
## télescopique. L'axe du tube passe par la chambre du haut du barillet.
func _build_mgl(rifle: Node3D) -> float:
	var tan := _mat(Color(0.56, 0.48, 0.35), 0.75)
	var dark := _mat(Color(0.11, 0.11, 0.1), 0.6, 0.2)
	var bore := _mat(Color(0.02, 0.02, 0.02), 0.9)
	# La poignée commune (inclinée autrement) laisse place à la sienne.
	for child in rifle.get_children():
		if child is MeshInstance3D:
			rifle.remove_child(child)
			child.free()
	# Relevé : pixels de la vue de profil (bouche à gauche) → repère de l'arme ;
	# poignée pistolet en (600, 215), axe du tube à y = 135.
	const K := 0.00087
	var at := func(x: float, y: float) -> Vector3:
		return Vector3(0.0, 0.025 - (y - 135.0) * K, 0.04 + (x - 600.0) * K)
	var span := func(width: float, x0: float, x1: float, y0: float, y1: float) -> Vector3:
		return Vector3(width, (y1 - y0) * K, (x1 - x0) * K)
	var mid := func(x0: float, x1: float, y0: float, y1: float) -> Vector3:
		return at.call((x0 + x1) * 0.5, (y0 + y1) * 0.5)
	var block := func(material: Material, width: float, x0: float, x1: float, y0: float, y1: float) -> MeshInstance3D:
		return _part(rifle, span.call(width, x0, x1, y0, y1), mid.call(x0, x1, y0, y1), material)
	var tube := func(material: Material, radius: float, x0: float, x1: float, y: float) -> MeshInstance3D:
		return _barrel(rifle, radius, (x1 - x0) * K, at.call((x0 + x1) * 0.5, y), material)

	# Tube : bouche renforcée qui dépasse du garde-main, âme noire.
	tube.call(tan, 0.027, 75.0, 280.0, 135.0)
	tube.call(tan, 0.031, 63.0, 118.0, 135.0)
	tube.call(bore, 0.02, 61.0, 64.0, 135.0)
	# Garde-main à quatre rails : corps, rails crantés dessus, dessous et sur
	# les flancs, lumières des flancs.
	block.call(tan, 0.07, 115.0, 275.0, 92.0, 186.0)
	for x in range(122, 272, 10):
		block.call(tan, 0.024, x, x + 6.0, 82.0, 92.0)
		block.call(tan, 0.024, x, x + 6.0, 186.0, 194.0)
		for side: float in [-1.0, 1.0]:
			var tooth: MeshInstance3D = block.call(tan, 0.01, x, x + 6.0, 128.0, 150.0)
			tooth.position.x = 0.04 * side
	for x in range(130, 262, 22):
		for y: float in [100.0, 160.0]:
			for side: float in [-1.0, 1.0]:
				var slot: MeshInstance3D = block.call(bore, 0.002, x, x + 14.0, y, y + 14.0)
				slot.position.x = 0.0352 * side
	# Poignée verticale striée sous le garde-main.
	var fore: MeshInstance3D = block.call(tan, 0.034, 152.0, 198.0, 192.0, 312.0)
	fore.rotation.x = deg_to_rad(-4.0)
	for y in range(205, 305, 14):
		block.call(tan, 0.037, 152.0, 198.0, y, y + 5.0).rotation.x = deg_to_rad(-4.0)
	block.call(tan, 0.04, 148.0, 202.0, 306.0, 318.0)
	# Barillet : flasque avant (et son montant jusqu'à la tige), six chambres
	# en lobes autour du noyau, flasque arrière.
	var axis := 185.0
	var plate := _barrel(rifle, 0.078, 34.0 * K, at.call(290.0, axis), tan)
	plate.name = "FrontPlate"
	block.call(tan, 0.05, 275.0, 312.0, 62.0, 130.0)
	var drum := _pivot(rifle, at.call(382.0, axis), "Cylinder")
	var core := _barrel(drum, 0.058, 150.0 * K, Vector3.ZERO, tan)
	core.name = "Core"
	var pitch := (axis - 135.0) * K
	for i in 6:
		var angle := TAU * i / 6.0
		var chamber := _barrel(drum, 0.026, 150.0 * K, Vector3(sin(angle) * pitch, cos(angle) * pitch, 0.0), tan)
		chamber.name = "Chamber%d" % i
	_barrel(rifle, 0.074, 18.0 * K, at.call(466.0, axis), tan)
	# Ressort du barillet : chapeau au centre de la flasque avant.
	_barrel(rifle, 0.022, 10.0 * K, at.call(268.0, axis), dark)
	# Tige supérieure (flasques → carcasse), rail et viseur à réflexion.
	tube.call(_m_weapon, 0.009, 300.0, 500.0, 78.0)
	block.call(tan, 0.03, 470.0, 505.0, 66.0, 96.0)
	block.call(tan, 0.022, 318.0, 430.0, 52.0, 62.0)
	for x in range(322, 428, 9):
		block.call(tan, 0.026, x, x + 5.0, 47.0, 53.0)
	block.call(dark, 0.06, 318.0, 430.0, -15.0, 47.0)
	block.call(dark, 0.05, 330.0, 420.0, -24.0, -15.0)
	tube.call(dark, 0.022, 300.0, 318.0, 10.0)
	tube.call(bore, 0.017, 298.0, 301.0, 10.0)
	var knob := _tube(rifle, 0.012, 0.016, at.call(380.0, 15.0) + Vector3(0.036, 0.0, 0.0), dark)
	knob.rotation.z = PI / 2.0
	# Fil de verrouillage sous le barillet.
	block.call(_m_weapon, 0.008, 300.0, 470.0, 270.0, 275.0)
	# Carcasse arrière : partie haute qui reçoit le tube de crosse, boîtier de
	# détente en biseau, pontet, détente.
	block.call(tan, 0.045, 470.0, 560.0, 92.0, 135.0)
	var housing: MeshInstance3D = block.call(tan, 0.04, 480.0, 565.0, 130.0, 182.0)
	housing.rotation.x = deg_to_rad(8.0)
	block.call(tan, 0.03, 540.0, 575.0, 132.0, 168.0)
	block.call(tan, 0.012, 485.0, 548.0, 210.0, 216.0)
	block.call(tan, 0.012, 485.0, 492.0, 180.0, 214.0)
	var trigger: MeshInstance3D = block.call(dark, 0.006, 515.0, 522.0, 180.0, 205.0)
	trigger.rotation.x = deg_to_rad(-15.0)
	# Poignée pistolet noire, inclinée vers l'arrière.
	var grip: MeshInstance3D = block.call(dark, 0.036, 572.0, 628.0, 150.0, 290.0)
	grip.rotation.x = deg_to_rad(-22.0)
	# Tube de crosse et crosse télescopique : corps, appui-joue, renfort
	# incliné, plaque de couche.
	tube.call(dark, 0.016, 500.0, 680.0, 110.0)
	block.call(tan, 0.042, 640.0, 815.0, 94.0, 132.0)
	var brace: MeshInstance3D = block.call(tan, 0.034, 650.0, 812.0, 168.0, 186.0)
	brace.rotation.x = deg_to_rad(36.0)
	block.call(tan, 0.04, 690.0, 812.0, 130.0, 170.0)
	block.call(dark, 0.046, 806.0, 834.0, 98.0, 252.0)
	# Obus dans la chambre du haut (culot visible quand on recharge).
	_rifle_mag = _barrel(rifle, 0.021, 0.012, at.call(462.0, 135.0) + Vector3(0.0, 0.0, 0.005), _mat(Color(0.75, 0.6, 0.25), 0.4, 0.7))
	_rifle_mag.name = "Shell"
	return (at.call(61.0, 135.0) as Vector3).z


## PGM Hécate II : fusil lourd à verrou en 12,7 mm. Boîtier massif, long
## canon à gros frein de bouche, crosse squelette réglable (busc, plaque de
## couche, monopode arrière), lunette de tir à longue distance avec ses
## tourelles, poignée de transport, bipied replié sous le garde-main,
## chargeur de 7 et levier de culasse à droite.
func _build_hecate(rifle: Node3D) -> float:
	# Boîtier et culasse.
	_part(rifle, Vector3(0.052, 0.085, 0.38), Vector3(0.0, 0.04, -0.06), _m_weapon)
	var bolt := _tube(rifle, 0.009, 0.06, Vector3(0.045, 0.06, 0.06), _m_weapon)
	bolt.rotation.z = PI / 2.0
	_sphere(rifle, 0.014, Vector3(0.078, 0.055, 0.06), _m_weapon)
	# Crosse squelette : busc, barre basse, plaque de couche, monopode.
	_part(rifle, Vector3(0.04, 0.035, 0.3), Vector3(0.0, 0.075, 0.27), _m_gear)
	var lower := _part(rifle, Vector3(0.032, 0.03, 0.28), Vector3(0.0, -0.025, 0.26), _m_weapon)
	lower.rotation.x = deg_to_rad(-6.0)
	_part(rifle, Vector3(0.03, 0.12, 0.03), Vector3(0.0, 0.025, 0.14), _m_weapon)
	_part(rifle, Vector3(0.055, 0.14, 0.035), Vector3(0.0, 0.03, 0.42), _m_gear)
	var monopod := _tube(rifle, 0.008, 0.09, Vector3(0.0, -0.07, 0.36), _m_weapon)
	monopod.name = "Monopod"
	# Chargeur de 7 (cartouches de 12,7 mm : large et profond).
	_rifle_mag = _part(rifle, Vector3(0.04, 0.1, 0.1), Vector3(0.0, -0.055, -0.1), _m_weapon)
	# Garde-main à rails, canon, frein de bouche à deux chambres.
	_part(rifle, Vector3(0.058, 0.065, 0.36), Vector3(0.0, 0.045, -0.43), _m_gear)
	for side: float in [-1.0, 1.0]:
		_part(rifle, Vector3(0.006, 0.012, 0.3), Vector3(0.031 * side, 0.045, -0.43), _m_weapon)
	var barrel := _tube(rifle, 0.017, 0.5, Vector3(0.0, 0.045, -0.85), _m_weapon)
	barrel.rotation.x = PI / 2.0
	_part(rifle, Vector3(0.054, 0.05, 0.12), Vector3(0.0, 0.045, -1.15), _m_weapon).name = "MuzzleBrake"
	for z: float in [-1.12, -1.18]:
		_part(rifle, Vector3(0.058, 0.032, 0.022), Vector3(0.0, 0.045, z), _m_dark)
	# Lunette : corps, objectif, oculaire, tourelles, colliers.
	var scope := _tube(rifle, 0.027, 0.32, Vector3(0.0, 0.145, -0.08), _m_weapon)
	scope.name = "Scope"
	scope.rotation.x = PI / 2.0
	var bell := _tube(rifle, 0.04, 0.08, Vector3(0.0, 0.145, -0.27), _m_weapon)
	bell.rotation.x = PI / 2.0
	var lens := _tube(rifle, 0.034, 0.005, Vector3(0.0, 0.145, -0.312), _m_lens)
	lens.rotation.x = PI / 2.0
	var eyepiece := _tube(rifle, 0.032, 0.06, Vector3(0.0, 0.145, 0.1), _m_weapon)
	eyepiece.rotation.x = PI / 2.0
	_tube(rifle, 0.016, 0.03, Vector3(0.0, 0.18, -0.08), _m_weapon)
	var windage := _tube(rifle, 0.016, 0.03, Vector3(0.035, 0.145, -0.08), _m_weapon)
	windage.rotation.z = PI / 2.0
	for z: float in [-0.17, 0.02]:
		_part(rifle, Vector3(0.034, 0.06, 0.022), Vector3(0.0, 0.1, z), _m_weapon)
	# Poignée de transport, devant la lunette.
	_part(rifle, Vector3(0.016, 0.012, 0.1), Vector3(0.0, 0.135, -0.36), _m_weapon)
	for z: float in [-0.4, -0.32]:
		_part(rifle, Vector3(0.016, 0.06, 0.012), Vector3(0.0, 0.1, z), _m_weapon)
	# Bipied replié sous le garde-main.
	_part(rifle, Vector3(0.05, 0.025, 0.04), Vector3(0.0, 0.0, -0.6), _m_weapon)
	for side: float in [-1.0, 1.0]:
		_part(rifle, Vector3(0.012, 0.012, 0.3), Vector3(0.018 * side, -0.005, -0.44), _m_weapon)
	return -1.21


## HK417 : grand AR en 7,62 mm, chargeur droit, garde-main long à rails,
## lunette à faible grossissement, silencieux, crosse réglable.
func _build_hk417(rifle: Node3D) -> float:
	_part(rifle, Vector3(0.05, 0.085, 0.3), Vector3(0.0, 0.04, -0.05), _m_weapon)
	_part(rifle, Vector3(0.042, 0.07, 0.22), Vector3(0.0, 0.035, 0.2), _m_weapon)
	_part(rifle, Vector3(0.04, 0.035, 0.12), Vector3(0.0, 0.085, 0.2), _m_weapon)
	_part(rifle, Vector3(0.046, 0.1, 0.03), Vector3(0.0, 0.02, 0.31), _m_gear)
	_rifle_mag = _part(rifle, Vector3(0.032, 0.13, 0.07), Vector3(0.0, -0.075, -0.09), _m_weapon)
	_rifle_mag.rotation.x = deg_to_rad(-6.0)
	_part(rifle, Vector3(0.056, 0.066, 0.38), Vector3(0.0, 0.045, -0.39), _m_gear)
	_part(rifle, Vector3(0.022, 0.012, 0.64), Vector3(0.0, 0.085, -0.27), _m_weapon)
	_part(rifle, Vector3(0.025, 0.07, 0.035), Vector3(0.0, -0.01, -0.38), _m_weapon)
	var scope := _barrel(rifle, 0.02, 0.2, Vector3(0.0, 0.125, -0.07), _m_weapon)
	scope.name = "Scope"
	_barrel(rifle, 0.027, 0.04, Vector3(0.0, 0.125, -0.18), _m_weapon)
	_barrel(rifle, 0.022, 0.004, Vector3(0.0, 0.125, -0.2), _m_lens)
	for z: float in [-0.12, -0.02]:
		_part(rifle, Vector3(0.028, 0.04, 0.02), Vector3(0.0, 0.1, z), _m_weapon)
	_barrel(rifle, 0.012, 0.08, Vector3(0.0, 0.045, -0.62), _m_weapon)
	_barrel(rifle, 0.024, 0.2, Vector3(0.0, 0.045, -0.76), _m_weapon)
	return -0.86


## M249 : boîtier carré à couvercle d'alimentation, boîte de bande sous le
## flanc gauche, poignée de transport, cache-canon ajouré, bipied replié,
## crosse squelette.
func _build_m249(rifle: Node3D) -> float:
	_part(rifle, Vector3(0.06, 0.1, 0.36), Vector3(0.0, 0.04, -0.06), _m_weapon)
	_part(rifle, Vector3(0.064, 0.025, 0.2), Vector3(0.0, 0.1, -0.08), _m_weapon)
	# Crosse squelette.
	_part(rifle, Vector3(0.04, 0.025, 0.26), Vector3(0.0, 0.07, 0.24), _m_weapon)
	_part(rifle, Vector3(0.04, 0.025, 0.26), Vector3(0.0, -0.01, 0.24), _m_weapon)
	_part(rifle, Vector3(0.045, 0.12, 0.03), Vector3(0.0, 0.03, 0.37), _m_gear)
	# Boîte de bande et bande engagée dans le boîtier.
	_rifle_mag = _part(rifle, Vector3(0.07, 0.11, 0.1), Vector3(-0.035, -0.07, -0.1), _m_gear)
	_part(rifle, Vector3(0.04, 0.02, 0.05), Vector3(-0.04, 0.0, -0.1), _m_steel)
	# Garde-main, cache-canon, canon et poignée de transport.
	_part(rifle, Vector3(0.058, 0.055, 0.16), Vector3(0.0, 0.0, -0.32), _m_weapon)
	_barrel(rifle, 0.016, 0.42, Vector3(0.0, 0.05, -0.48), _m_weapon)
	_part(rifle, Vector3(0.04, 0.03, 0.22), Vector3(0.0, 0.08, -0.38), _m_gear)
	_part(rifle, Vector3(0.03, 0.03, 0.03), Vector3(0.0, 0.105, -0.25), _m_weapon)
	var handle := _part(rifle, Vector3(0.016, 0.022, 0.12), Vector3(0.0, 0.125, -0.3), _m_weapon)
	handle.rotation.x = -0.25
	_barrel(rifle, 0.021, 0.05, Vector3(0.0, 0.05, -0.71), _m_weapon)
	for side: float in [-1.0, 1.0]:
		var leg := _part(rifle, Vector3(0.01, 0.01, 0.26), Vector3(0.022 * side, 0.02, -0.5), _m_weapon)
		leg.rotation.y = 0.04 * side
	return -0.74


func _shoulder_position(side: float) -> Vector3:
	return Vector3(SHOULDER_HALF_WIDTH * side, 0.50, 0.0)


## Bras articulé : pivot d'épaule → bras → pivot de coude → avant-bras et main.
## Au repos (rotations nulles), le bras pend vers le bas.
func _build_arm(side: float) -> void:
	var shoulder := _pivot(_torso, _shoulder_position(side), "ShoulderL" if side < 0.0 else "ShoulderR")
	# Épaule, bras effilé, écusson d'équipe.
	var arm := 0.88 if _female else 1.0
	# Rotule de l'épaule (comble le creux quand le bras se lève), puis bras
	# sculpté : deltoïde qui rentre dans le torse, biceps, triceps.
	_sphere(shoulder, 0.05 * arm, Vector3(-0.014 * side, -0.012, 0.0), _m_top)
	if _recon:
		_build_recon_sleeve(shoulder, side, arm)
	elif _multicam:
		_build_mc_arm_guard(shoulder, side, arm)
	else:
		# Écusson incliné sur la pente du deltoïde.
		var top := _arm_relief(-0.05, arm)
		var bottom := _arm_relief(-0.12, arm)
		var patch := _box(shoulder, Vector3(0.012, 0.07, 0.07), Vector3((0.061 + maxf(_arm_relief(-0.085, arm), (top + bottom) * 0.5)) * side, -0.085, 0.0), _m_team)
		patch.rotation.z = atan2(top - bottom, 0.07) * side
	if outfit and outfit.specialty == &"medic":
		# Brassard blanc à croix rouge.
		var swell := _arm_relief(-0.17, arm)
		var band := _tapered(shoulder, 0.0625 + swell, 0.061 + swell, 0.06, Vector3(0.0, -0.17, 0.0), _m_white)
		band.name = "Armband"
		_box(band, Vector3(0.006, 0.04, 0.012), Vector3((0.062 + swell) * side, 0.0, 0.0), _m_red)
		_box(band, Vector3(0.006, 0.012, 0.04), Vector3((0.062 + swell) * side, 0.0, 0.0), _m_red)
	# Coude, avant-bras, manchette et main gantée (pouce vers l'avant).
	var elbow := _pivot(shoulder, Vector3(0.0, -UPPER_ARM_LENGTH, 0.0), "Elbow")
	# Bras, coude et avant-bras d'un seul tenant, déformés par le squelette.
	_skinned_limb(&"arm", shoulder, elbow, side, UPPER_ARM_LENGTH, arm * _limb_bulk(), arm * _limb_bulk(), 0.0, _m_top, UPPER_ARM_LENGTH / ARM_SECTIONS_LENGTH, FOREARM_LENGTH / ARM_SECTIONS_LENGTH)
	# Plis de la manche au creux du coude.
	_add_folds(FoldKind.ELBOW, elbow, [
		[shoulder, Vector3(0.0, -UPPER_ARM_LENGTH + 0.04, -0.03 * arm), 0.042 * arm, 0.0],
		[elbow, Vector3(0.0, -0.035, -0.032 * arm), 0.042 * arm, 0.0],
		[elbow, Vector3(0.0, -0.062, -0.032 * arm), 0.04 * arm, 0.0],
	], _m_top)
	# Poignet nu (civil) ou manchette du gant, qui sort de la manche.
	if _civil:
		_tapered(elbow, 0.027, 0.025, 0.05, Vector3(0.0, -FOREARM_LENGTH + 0.025, 0.0), _m_glove).scale.x = 0.85
	else:
		_tapered(elbow, 0.037, 0.035, 0.04, Vector3(0.0, -FOREARM_LENGTH + 0.03, 0.0), _m_glove)
	if _multicam:
		_build_mc_forearm(elbow, side, arm)
	_build_hand(elbow, side)
	_arm_joints.append(shoulder)
	_arm_joints.append(elbow)
	if side < 0.0:
		# Chargeur tenu en main pendant le rechargement.
		var held := _box(elbow, Vector3(0.03, 0.06, 0.17), Vector3(0.0, -FOREARM_LENGTH - HELD_SHIFT - 0.05, -0.04), _m_weapon)
		held.visible = false
		_hand_mag = held
	if side > 0.0:
		# Couteau de combat dans la main droite, sorti seulement pour frapper.
		_knife = _pivot(elbow, Vector3(0.0, -FOREARM_LENGTH - HELD_SHIFT - 0.03, 0.0), "Knife")
		_box(_knife, Vector3(0.028, 0.09, 0.032), Vector3.ZERO, _m_gear)
		_box(_knife, Vector3(0.012, 0.19, 0.03), Vector3(0.0, -0.13, 0.0), _m_steel)
		_knife.visible = false
		# Grenade tenue pendant le lancer.
		_hand_grenade = _pivot(elbow, Vector3(0.0, -FOREARM_LENGTH - HELD_SHIFT - 0.04, -0.02), "HandGrenade")
		_sphere(_hand_grenade, 0.036, Vector3.ZERO, _m_grenade)
		_box(_hand_grenade, Vector3(0.012, 0.05, 0.02), Vector3(0.03, 0.02, 0.0), _m_steel)
		_hand_grenade.visible = false
		# Fumigène : boîte cylindrique grise à bande blanche.
		_hand_smoke = _pivot(elbow, Vector3(0.0, -FOREARM_LENGTH - HELD_SHIFT - 0.04, -0.02), "HandSmoke")
		var can := _tapered(_hand_smoke, 0.03, 0.03, 0.13, Vector3.ZERO, _m_smoke)
		can.rotation.x = PI / 2.0
		var band := _tapered(_hand_smoke, 0.031, 0.031, 0.025, Vector3(0.0, 0.0, -0.035), _m_smoke_band)
		band.rotation.x = PI / 2.0
		_hand_smoke.visible = false
		# Hachette : manche qui prolonge le poing, fer à son extrémité, tranchant
		# vers l'avant.
		_hatchet = _pivot(elbow, Vector3(0.0, -FOREARM_LENGTH - HELD_SHIFT - 0.04, 0.0), "Hatchet")
		_box(_hatchet, Vector3(0.026, 0.36, 0.03), Vector3(0.0, -0.1, 0.0), _m_wood)
		_box(_hatchet, Vector3(0.016, 0.06, 0.12), Vector3(0.0, -0.25, -0.035), _m_steel)
		_box(_hatchet, Vector3(0.008, 0.085, 0.02), Vector3(0.0, -0.25, -0.1), _m_steel)
		_hatchet.visible = false
		_hand_pebble = _pivot(elbow, Vector3(0.0, -FOREARM_LENGTH - HELD_SHIFT - 0.04, -0.02), "HandPebble")
		_sphere(_hand_pebble, 0.028, Vector3.ZERO, _m_pebble)
		_hand_pebble.visible = false


## Main gantée articulée : paume, quatre doigts de deux phalanges et pouce,
## qui se referment vers la paume (côté intérieur, vers le corps) selon
## `_curl` (`_animate_fingers`).
func _build_hand(elbow: Node3D, side: float) -> void:
	var wrist := -FOREARM_LENGTH
	# Main nue (civil) : paume plus mince, doigts plus fins, ongles ;
	# gantée : plus épaisse.
	var bare := _civil
	var thin := 0.82 if bare else 1.0
	_ellipsoid(elbow, 0.036, Vector3(0.62 * (0.85 if bare else 1.0), 0.6 + PALM_LENGTH / 0.06, 1.0 if not bare else 0.94), Vector3(0.0, wrist - PALM_LENGTH * 0.45, 0.0), _m_glove).name = "Hand"
	var nail := _mat((_m_skin.albedo_color as Color).lightened(0.25).lerp(Color(0.85, 0.62, 0.6), 0.3), 0.35) if bare else null
	var joints: Array[Node3D] = []
	# Doigts et pouce : un seul maillage déformé par le squelette
	# (`BodyMesh.hand`), un os par phalange.
	var digits: Array = []
	for i in 4:
		var z := -0.024 + 0.016 * i
		var length := (0.03 - 0.004 * absf(i - 1.4)) * FINGER_SCALE
		if bare:
			# Doigts nus plus longs que gantés, l'auriculaire nettement plus court.
			length *= 1.08 if i < 3 else 0.92
		var knuckle := _pivot(elbow, Vector3(0.0, wrist - PALM_LENGTH, z), "Finger%d" % i)
		var middle := _pivot(knuckle, Vector3(0.0, -length, 0.0), "Phalanx")
		digits.append([knuckle.position, Vector3.DOWN, length, length * 0.9, 0.0085 * thin, 0.0078 * thin])
		if bare:
			# Ongle sur le dos du bout du doigt (côté extérieur de la main).
			_ellipsoid(middle, 0.0052, Vector3(0.35, 1.25, 1.0), Vector3(0.0058 * side, -length * 0.72, 0.0), nail).name = "Nail"
			# Jointure saillante sur le dos de la main.
			_sphere(knuckle, 0.0075, Vector3(0.0035 * side, 0.002, 0.0), _m_glove)
		joints.append_array([knuckle, middle])
	var thumb := _pivot(elbow, Vector3(-0.008 * side, wrist - PALM_LENGTH * 0.4, -0.026), "Thumb")
	if bare:
		_ellipsoid(thumb, 0.006, Vector3(0.4, 1.2, 1.0), Vector3(0.0065 * side, -0.036, -0.002), nail).name = "Nail"
	thumb.rotation.x = 0.55
	var thumb_radius := 0.0105 * (0.86 if bare else 1.0)
	digits.append([thumb.position + thumb.basis * Vector3(0.0, 0.005, 0.0), thumb.basis * Vector3.DOWN, 0.047 * (1.0 + (FINGER_SCALE - 1.0) * 0.6), 0.0, thumb_radius, thumb_radius * 0.9])
	joints.append(thumb)
	_fingers.append(joints)
	# Os : 0 la main (coude), puis phalange de base et bout de chaque doigt,
	# enfin le pouce (d'un seul os).
	var bones: Array = [elbow]
	bones.append_array(joints)
	_skinned(BodyMesh.hand(digits), bones, elbow, _m_glove, "HandLSkin" if side < 0.0 else "HandRSkin")
	if _multicam:
		# Gant renforcé : coque sur les jointures, protections des doigts,
		# paume plus sombre.
		var shell := _mat((_m_glove.albedo_color as Color).darkened(0.25), 0.6)
		_box(elbow, Vector3(0.012, 0.024, 0.066), Vector3(0.017 * side, wrist - PALM_LENGTH + 0.002, -0.002), shell).name = "KnuckleGuard"
		_box(elbow, Vector3(0.01, 0.03 + PALM_LENGTH - 0.052, 0.05), Vector3(0.016 * side, wrist - PALM_LENGTH * 0.45, 0.0), shell)
		for j in 4:
			var knuckle := joints[j * 2] as Node3D
			_box(knuckle, Vector3(0.007, 0.014, 0.012), Vector3(0.007 * side, -0.016, 0.0), shell)
		_ellipsoid(elbow, 0.033, Vector3(0.3, 0.5 + PALM_LENGTH / 0.06, 0.95), Vector3(-0.015 * side, wrist - PALM_LENGTH * 0.45, 0.0), shell)


## Doigts : 0 = main ouverte, 1 = poing serré (sur une arme, un objet).
## `curl` : fermeture visée pour la main gauche (x) et droite (y).
func _animate_fingers(curl: Vector2, delta: float) -> void:
	_curl = _curl.lerp(curl, 1.0 - exp(-14.0 * delta))
	for hand in _fingers.size():
		var side := -1.0 if hand == 0 else 1.0
		var amount: float = _curl.x if hand == 0 else _curl.y
		var joints: Array = _fingers[hand]
		for i in 8:
			# Phalanges vers la paume : rotation autour de l'axe avant-arrière.
			(joints[i] as Node3D).rotation.z = -side * amount * (1.45 if i % 2 == 0 else 1.6)
		var thumb: Node3D = joints[8]
		thumb.rotation = Vector3(0.55 + 0.35 * amount, 0.0, -side * 0.9 * amount)


## Rotations [épaule gauche, coude gauche, épaule droite, coude droit] qui
## amènent les mains aux positions données (repère du torse).
func _solve_arms(left_hand: Vector3, right_hand: Vector3, pole_hint: Vector3 = ARM_POLE) -> Array:
	var pose: Array = []
	for side: float in [-1.0, 1.0]:
		var shoulder := _shoulder_position(side)
		var to_hand := (left_hand if side < 0.0 else right_hand) - shoulder
		var reach := minf(to_hand.length(), UPPER_ARM_LENGTH + FOREARM_LENGTH - 0.01)
		var dir := to_hand.normalized()
		var hand := shoulder + dir * reach
		var along := (UPPER_ARM_LENGTH * UPPER_ARM_LENGTH - FOREARM_LENGTH * FOREARM_LENGTH + reach * reach) / (2.0 * reach)
		var height := sqrt(maxf(UPPER_ARM_LENGTH * UPPER_ARM_LENGTH - along * along, 0.0))
		var pole := Vector3(pole_hint.x * side, pole_hint.y, pole_hint.z)
		pole = (pole - dir * pole.dot(dir)).normalized()
		var elbow := shoulder + dir * along + pole * height
		var upper := _basis_pointing_down(elbow - shoulder)
		var lower := _basis_pointing_down(hand - elbow)
		pose.append(upper.get_rotation_quaternion())
		pose.append((upper.inverse() * lower).get_rotation_quaternion())
	return pose


## Base orthonormée dont l'axe -Y suit `direction`.
func _basis_pointing_down(direction: Vector3) -> Basis:
	var y := -direction.normalized()
	var x := y.cross(Vector3.BACK)
	if x.length_squared() < 0.0001:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, y, x.cross(y))


# --- Primitives -------------------------------------------------------------

## Copie de l'étoffe `material` qui lit les couleurs de sommet du corps
## (`BodyMesh._shade` : ombre des creux, salissure) ; une par étoffe.
func _shaded(material: Material) -> Material:
	var standard := material as StandardMaterial3D
	if standard == null:
		return material
	if not _shaded_cache.has(standard):
		var copy := standard.duplicate() as StandardMaterial3D
		copy.vertex_color_use_as_albedo = true
		_shaded_cache[standard] = copy
	return _shaded_cache[standard]


## Copie de l'étoffe `material` teintée de boue (bas du pantalon), comme la
## salissure la plus forte de `BodyMesh._shade`.
func _muddy(material: StandardMaterial3D) -> StandardMaterial3D:
	var key := "mud"
	if not _shaded_cache.has(key):
		var copy := material.duplicate() as StandardMaterial3D
		# Teinte linéaire (couleur de sommet) ramenée en sRGB (couleur d'albédo).
		copy.albedo_color = ((material.albedo_color as Color).srgb_to_linear() * Color(0.82, 0.68, 0.47)).linear_to_srgb()
		_shaded_cache[key] = copy
	return _shaded_cache[key]


## Peau : diffusion sous la surface (mode peau) et reflet plus doux que
## l'étoffe.
func _skin_mat(color: Color) -> StandardMaterial3D:
	var material := _mat(color, 0.62)
	material.metallic_specular = 0.35
	material.subsurf_scatter_enabled = subsurface
	material.subsurf_scatter_strength = 0.35
	material.subsurf_scatter_skin_mode = true
	return material


func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _pivot(parent: Node3D, at: Vector3, node_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = at
	parent.add_child(node)
	return node


func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	parent.add_child(instance)
	return instance


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, at, material)


## Pièce rembourrée (poche, sac, panneau de gilet) : bloc aux arêtes
## chanfreinées, haut resserré de `taper` ; trop mince pour un biseau
## (écusson, sangle), une simple boîte.
func _padded(parent: Node3D, size: Vector3, at: Vector3, material: Material, taper: float = 0.0) -> MeshInstance3D:
	var thinnest := minf(size.x, minf(size.y, size.z))
	if thinnest < 0.012:
		return _box(parent, size, at, material)
	return _mesh(parent, LowPoly.block(size, clampf(thinnest * 0.22, 0.002, 0.014), taper), at, material)


## Sphère à facettes (style low poly des vêtements et de l'équipement).
func _sphere(parent: Node3D, radius: float, at: Vector3, material: Material) -> MeshInstance3D:
	return _mesh(parent, LowPoly.ball(radius, 10, 6), at, material)


## Tronc de cône (membres, buste) : rayons du haut et du bas.
func _tapered(parent: Node3D, top: float, bottom: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	return _mesh(parent, LowPoly.frustum(top, bottom, height, 10), at, material)


func _capsule(parent: Node3D, radius: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	return _mesh(parent, LowPoly.capsule(radius, height, 8, 2), at, material)


## Sphère déformée (`proportions` : facteurs par axe).
enum FoldKind { KNEE, HIP, ELBOW }


## Plis du tissu : bourrelets aplatis (centre, rayon, inclinaison autour de
## l'axe avant-arrière), un par entrée [pivot, position, rayon, roulis],
## qui n'apparaissent que si l'articulation `joint` se plie.
func _add_folds(kind: FoldKind, joint: Node3D, specs: Array, material: Material) -> void:
	var ridges: Array[MeshInstance3D] = []
	for spec: Array in specs:
		var ridge := _ellipsoid(spec[0], spec[2], FOLD_SHAPE, spec[1], material)
		ridge.name = "Fold"
		ridge.rotation.z = spec[3]
		ridge.visible = false
		ridges.append(ridge)
	_folds.append({"kind": kind, "joint": joint, "ridges": ridges})


## Bourrelet d'un pli : large autour du membre, mince, peu profond.
const FOLD_SHAPE := Vector3(1.0, 0.11, 0.42)


## Les plis se creusent avec la flexion du genou, de la hanche (cuisse vers
## l'avant) et du coude.
func _update_folds() -> void:
	for fold in _folds:
		var joint: Node3D = fold["joint"]
		var bend := 0.0
		match fold["kind"]:
			FoldKind.KNEE:
				bend = -joint.rotation.x / 1.6
			FoldKind.HIP:
				bend = joint.rotation.x / 1.4
			FoldKind.ELBOW:
				bend = joint.quaternion.get_angle() / 1.8
		bend = clampf(bend, 0.0, 1.0)
		for ridge: MeshInstance3D in fold["ridges"]:
			ridge.visible = bend > 0.12
			if ridge.visible:
				ridge.scale = FOLD_SHAPE * Vector3(1.0, lerpf(0.4, 1.0, bend), lerpf(0.7, 1.0, bend))


## Volume sculpté (`BodyMesh`) posé au pivot `parent`.
## Membre d'un seul tenant (`BodyMesh.skinned_limb`) : deux os du squelette
## suivent les pivots `upper` (hanche, épaule) et `lower` (genou, coude,
## à `joint` m sous `upper` au repos) ; le maillage, dans le repère de
## `upper`, plie en douceur à la jointure.
## Plus forte saillie des muscles autour du bras à la hauteur `y` (repère de
## l'épaule) : l'équipement posé sur la manche passe par-dessus.
func _arm_relief(y: float, arm: float) -> float:
	var most := 0.0
	for angle: float in [0.0, 35.0, 60.0, 90.0, 120.0, 180.0]:
		most = maxf(most, BodyMesh.upper_arm_relief(angle, y, UPPER_ARM_LENGTH / ARM_SECTIONS_LENGTH, arm * _limb_bulk(), _limb_tone()))
	return most


## Dosage des reliefs des muscles : plus discrets chez une femme.
func _limb_tone() -> float:
	return 0.6 if _female else 1.0


func _skinned_limb(kind: StringName, upper: Node3D, lower: Node3D, side: float, joint: float, upper_scale: float, lower_scale: float, flare: float, material: Material, upper_length: float = 1.0, lower_length: float = 1.0) -> MeshInstance3D:
	# Os d'aide à la jointure : moitié de la rotation du bas (`_sync_skin`) ;
	# le pli garde son volume au lieu de se pincer.
	var middle := _pivot(upper, lower.position, "%sMid" % lower.name)
	_joint_mids.append([middle, lower])
	var mesh := BodyMesh.skinned_limb(kind, side, joint, upper_scale, lower_scale, flare, JOINT_BLEND, upper_length, lower_length, _limb_tone())
	return _skinned(mesh, [upper, lower, middle], upper, _shaded(material), "%sSkin" % upper.name)


## Maillage déformé par le squelette : l'os n° k de `mesh` suit le pivot
## `pivots[k]` ; les sommets sont dans le repère du pivot `space`, pris dans
## sa pose au moment de la construction.
func _skinned(mesh: ArrayMesh, pivots: Array, space: Node3D, material: Material, node_name: String) -> MeshInstance3D:
	if _skeleton == null:
		_skeleton = Skeleton3D.new()
		_skeleton.name = "Skeleton"
		_body.add_child(_skeleton)
	var skin := Skin.new()
	var space_pose := _body_space(space)
	for pivot: Node3D in pivots:
		var bone := _bone_of(pivot)
		# Liaison : du repère du maillage à celui de l'os, au repos.
		skin.add_named_bind(_skeleton.get_bone_name(bone), _skeleton.get_bone_rest(bone).affine_inverse() * space_pose)
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.skin = skin
	instance.material_override = material
	_skeleton.add_child(instance)
	instance.skeleton = NodePath("..")
	_sync_skin()
	return instance


## Os du squelette qui suit `pivot` (créé au besoin, nommé d'après son
## chemin depuis le corps : « Hips_LegL_Knee »).
func _bone_of(pivot: Node3D) -> int:
	var index := _skin_pivots.find(pivot)
	if index >= 0:
		return index
	var names: Array[String] = []
	var node: Node = pivot
	while node != null and node != _body:
		names.push_front(String(node.name))
		node = node.get_parent()
	var bone := _skeleton.add_bone("_".join(names))
	_chain.clear()
	_skeleton.set_bone_rest(bone, _body_space(pivot))
	_skin_pivots.append(pivot)
	return bone


## Repère du pivot `node` dans celui du corps (`_body`, sans échelle).
func _body_space(node: Node3D) -> Transform3D:
	var result := node.transform
	var parent := node.get_parent() as Node3D
	while parent != null and parent != _body:
		result = parent.transform * result
		parent = parent.get_parent() as Node3D
	return result


## Les os du squelette reprennent la pose des pivots qu'ils suivent. Les
## repères sont calculés une fois par pivot, chacun à partir de celui de son
## parent, dans l'ordre de `_chain` (parents d'abord, pivots intermédiaires
## sans os compris).
func _sync_skin() -> void:
	if _skeleton == null:
		return
	if _neck_mid:
		_neck_mid.quaternion = Quaternion.IDENTITY.slerp(_head.quaternion, 0.5)
	for pair: Array in _joint_mids:
		(pair[0] as Node3D).quaternion = Quaternion.IDENTITY.slerp((pair[1] as Node3D).quaternion, 0.5)
	if _chain.is_empty():
		_build_chain()
	var spaces: Array[Transform3D] = []
	spaces.resize(_chain.size())
	for i in _chain.size():
		var parent := _chain_parents[i]
		spaces[i] = _chain[i].transform if parent < 0 else spaces[parent] * _chain[i].transform
	for bone in _bone_slots.size():
		_skeleton.set_bone_pose(bone, spaces[_bone_slots[bone]])


## Ordre de calcul des repères : chaque pivot des os et ses ancêtres jusqu'au
## corps, un parent avant ses enfants.
func _build_chain() -> void:
	_chain.clear()
	var parents: Array[int] = []
	var slots: Array[int] = []
	for pivot in _skin_pivots:
		var line: Array[Node3D] = []
		var node: Node = pivot
		while node != null and node != _body:
			line.push_front(node as Node3D)
			node = node.get_parent()
		for k in line.size():
			if not _chain.has(line[k]):
				_chain.append(line[k])
				parents.append(-1 if k == 0 else _chain.find(line[k - 1]))
		slots.append(_chain.find(pivot))
	_chain_parents = PackedInt32Array(parents)
	_bone_slots = PackedInt32Array(slots)


func _limb(parent: Node3D, mesh: ArrayMesh, material: Material) -> MeshInstance3D:
	return _mesh(parent, mesh, Vector3.ZERO, material)


func _ellipsoid(parent: Node3D, radius: float, proportions: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var piece := _sphere(parent, radius, at, material)
	piece.scale = proportions
	return piece


func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	return _mesh(parent, LowPoly.frustum(radius, radius, height, 8), at, material)
