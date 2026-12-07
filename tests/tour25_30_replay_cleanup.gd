extends RefCounted
## Native portrait runs can finish hundreds of fixed simulation frames before
## the audio mix thread disposes its Ogg buffers. Drain real elapsed time on
## rendered replays, after all route assertions. No delay in shipped gameplay.
static func done(tree:SceneTree,game:Node)->void:
	for sound in game.find_children("*","AudioStreamPlayer",true,false):
		sound.stop();sound.stream=null
	game.queue_free()
	if DisplayServer.get_name()!="headless":
		for i in 12:
			OS.delay_msec(12)
			await tree.process_frame
	for i in 3:await tree.process_frame
	tree.quit(0)
