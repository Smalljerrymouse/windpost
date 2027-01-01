extends "res://packet_craft.gd"
## Elliptical inlays on the three landings. The original gallery symbols
## begin at +.028 m. All edges here stay below them and the actor shadows.
const LOOM=Color(.18,.52,.55,.25)

func salon():
	var p=U*.005
	surface(p-Z*.462,18.706,11.008,Color("978471"))
	for side in [-1,1]:surface(p+X*6.08*side+Z*5.504,6.54,.924,Color("978471"))
	for i in range(-8,9):
		for k in range(-5,6):
			var swatch=Color("dfd3bc") if (i+k)%2==0 else Color("e8dfc9")
			var z=k*1.078
			if k==5 and absi(i)<3:continue
			surface(p+Vector3(i*1.092,.003,z),1.082,1.068,swatch)
	# Inlaid rails and long panels frame the boarding counter and mirror.
	for s in [-1,1]:
		for rail in [[9.061,.284,NIGHT],[8.917,.103,BRASS],[8.684,.11,OXIDE],[8.544,.036,GOLD]]:
			surface(p+U*.006+X*s*rail[0],rail[1],11.944,rail[2])
		for rail in [[5.781,.229,NIGHT],[5.627,.056,GOLD],[5.521,.044,OXIDE]]:
			var mid=(8.54+2.81)*.5
			surface(p+U*.008+X*s*mid+Z*rail[0],5.73,rail[1],rail[2])
			surface(p+U*.008+X*s*4.271-Z*rail[0],8.542,rail[1],rail[2])
		for k in range(-2,4):
			var q=p+U*.006+Vector3(s*6.3,0,k*1.34)
			diamond(q,X*.201,Z*.349,BAY)
			diamond(q+U*.002,X*.127,Z*.244,GOLD)
			diamond(q+U*.004,X*.059,Z*.119,DEEP)
		for n in [-1,1]:
			var z=-4.777 if n<0 else 4.39
			var len=2.619 if n<0 else 1.31
			var q=p+U*.008+Z*z
			surface(q+s*X*.791,1.582,len,DEEP)
			for data in [[1.468,.071,GOLD],[1.326,.033,MILK]]:
				surface(q+U*.002+X*s*data[0],data[1],len,data[2])
		var spot=Vector3(s*4.5,.013,-3.826)
		for data in [[1.630,.965,NIGHT],[1.559,.953,GOLD],[1.462,.972,OXIDE]]:
			orbit(spot,X*data[0],Z*data[0],data[1],data[2],48)
	# Leave the well completely open, including both inside corners.
	for i in vertices.size():
		var v=vertices[i]
		if v.z>4.79 and absf(v.x)<2.803:v.z=minf(v.z,5.044)
		vertices[i]=v
	disk(Vector3(0,.023,0),3.79,3.79,LOOM,96)
	# The gallery has its own gold lettering, cups and strips of braid.
	# Let them sit on plain velvet, without the lighter weave crossing them.
	var badge=Vector3(-2.61,.0248,-1.089)
	surface(badge,1.638,.518,BRASS)
	surface(badge+U*.0017,1.601,.483,NIGHT)
	for hand in [-1,1]:
		var at=Vector3(hand*2.586,.0248,.656)
		for border in [0.,.035]:
			var side=X*(.36-border)
			var start=at-Z*.73+U*border*.049
			var end=at+Z*(.621-border)+U*border*.049
			var dye=BRASS if border==0. else NIGHT
			quad(start-side,start+side,end+side,end-side,dye)
			tri(end-side,end+side,end+Z*.20,dye)
	disk(Vector3(0,.021,-8.8),2.304,2.304,LOOM,72)
	disk(Vector3(0,2.261,-39.463),4.116,4.116,LOOM,96)
	# Striped runner leading up from the open deck.
	for s in [-1,1]:
		surface(Vector3(3.12*s,2.251,-34.57),.092,2.741,BRASS)
		surface(Vector3(2.96*s,2.251,-34.57),.037,2.741,IVORY)
		for n in 3:
			var q=Vector3(0,2.269,-33.71-.588*n)
			var d=X*.534*s
			quad(q-Z*.153,q+Z*.009,q+Z*.211+d,q+Z*.061+d,IVORY)
