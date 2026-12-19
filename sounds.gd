extends Node
# Short, local mono samples. Never changes system audio.
const RATE=24000
var bank={}
var muted=false

func _ready():
	var rng=RandomNumberGenerator.new()
	rng.seed=711
	for pair in [["shot",.48],["blast",.69],["valve",1.6],["boot",.13],["impact",.25],["metal",.32],["glass",.55],["paper",.45]]:
		var sample=AudioStreamWAV.new()
		sample.format=AudioStreamWAV.FORMAT_16_BITS
		sample.mix_rate=RATE
		var bytes=PackedByteArray()
		var frames=int(pair[1]*RATE)
		bytes.resize(frames*2)
		var low=0.
		for i in frames:
			var t=float(i)/RATE
			var grit=rng.randf_range(-1.,1.)
			low=low*.79+grit*.21
			var v=0.
			match pair[0]:
				"shot","blast":
					var k=1. if pair[0]=="shot" else .67
					v=(grit*.94*exp(-t*69.)+low*1.45*exp(-t*9.*k)+sin(410.*k*t+24.*(1.-exp(-36.*t)))*.69*exp(-21.*k*t))
				"valve":
					v=(grit-low)*.48*min(t*17.,1.)*exp(-2.42*t)+.08*sin(3800.*t)*exp(-4.*t)
				"boot","impact":
					v=(low+sin(t*617.)*.44)*exp(-t*(40. if pair[0]=="boot" else 20.))
				"glass":
					v=(sin(t*10244.)+.42*sin(t*17412.))*.38*exp(-t*10.)
				"paper":
					v=(grit-low)*(.06+.15*sin(22.*t)**2)*sin(t*PI/.45)
				"metal":
					v=(.43*sin(4740.*t)+.24*sin(7985.*t)+.47*grit*exp(-56.*t))*exp(-t*16.)
			bytes.encode_s16(i*2,int(clamp(v,-1.,1.)*25700))
		sample.data=bytes
		bank[pair[0]]=sample

func cue(key,db=-8.,pitch=1.):
	if muted or DisplayServer.get_name()=="headless": return
	var player=AudioStreamPlayer.new()
	add_child(player)
	player.stream=bank[key]
	player.pitch_scale=pitch
	player.volume_db=db
	player.finished.connect(player.queue_free)
	player.play()
