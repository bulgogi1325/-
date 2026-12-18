class_name ObjectCodes
extends Resource
## 오브젝트 ID와 씬 목록 (콘솔 player.placeatme가 씀). ID는 그 물체 stats의 code와 같게 적는다.
## 새 물건, 문, 적, 아이템을 만들면 여기에 더한다 (PR 물건, DR 문, EN 적, IT 아이템).

@export var scenes: Dictionary[String, PackedScene] = {}
## 문(DR)처럼 씬 하나에 종류별 데이터를 바꿔 끼우는 물체: ID -> 씬에 넣을 stats 리소스. 없으면 씬 그대로.
@export var stats: Dictionary[String, Resource] = {}
