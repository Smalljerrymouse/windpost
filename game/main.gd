extends Node3D
const Book=preload("res://book.gd")
const LAN=preload("res://lan.gd")
const Journey=preload("res://journey.gd")
const Trail=preload("res://trail.gd")
const UI=preload("res://astrolabe_ui.gd")
const R=preload("res://deck.gd")
const FX=preload("res://foley.gd")
var book
var lan=LAN.new()
var sim=Journey.new()
var view=Trail.new()
var ui=UI.new()
var audio=FX.new()
var ready_for_input=false
var next_rocks=preload("res://next_rocks.gd").new()
var qa_profile=""
func _ready():
	randomize()
	book=Book.new() if qa_profile=="" else Book.new(qa_profile)
	add_child(lan)
	add_child(sim)
	add_child(view)
	add_child(audio)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	sim.setup(lan,book)
	audio.setup(book)
	audio.setup_voices(sim)
	view.setup(sim,book)
	sim.built.connect(func(): view.load_scene(sim.r))
	sim.sound.connect(audio.play)
	ui.setup(sim,book,view,lan)
	ui.request.connect(_request)
	_request("prefs")
	home()
	ready_for_input=true
func home():
	if sim.running: sim.stop()
	else: lan.close()
	var r=R.new()
	r.build(830001,-1,1)
	view.load_scene(r,true)
	ui.change("home")
	ui.timer=0
	ui.badge_time=0
func _request(kind):
	match kind:
		"exit":
			book.save()
			await audio.drain_for_exit()
			if is_inside_tree():get_tree().quit()
		"home": home()
		"prefs":
			preload("res://field_quality.gd").apply(book,get_viewport())
			preload("res://grove_detail.gd").set_level(preload("res://field_quality.gd").level(book))
func _physics_process(delta):
	if not ready_for_input or not sim.running: return
	if not ui.live() and not lan.online(): return
	var input=ui.poll()
	sim.step(delta,input[0],input[1],input[2],input[3])
func _process(delta):
	if not ready_for_input: return
	view.tick(minf(0.08,delta))
	audio.tick(delta,sim)
	next_rocks.tick(sim,delta)
func _exit_tree():
	next_rocks.settle()
func _notification(what):
	if not ready_for_input: return
	if what==NOTIFICATION_WM_WINDOW_FOCUS_IN:ui.helm.focus(ui,true)
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:ui.helm.focus(ui,false)
	if what==NOTIFICATION_WM_GO_BACK_REQUEST: ui.back()
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST]:
		ui.clear_inputs()
		ui.tide_ui.aiming=false
		if sim.running:
			sim.persist()
			if not lan.online() and ui.live() and not sim.me.did_finish:
				# The normal pause menu can return to play, retry or hide the HUD.
				# Release a voluntary close-up before any of these restores input.
				if ui.page=="laugh":sim.skip_laugh()
				ui.change("pause")
		else: book.save()
