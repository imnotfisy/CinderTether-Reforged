extends RefCounted

# Rows run from the outer edge to the centreline. Pairs of limbs
# articulate around the core on a four-frame beat.
const CORES = [
	["       ##","      #hg","     #hmm","    #hmdm","   #gmd##","   #m#hww","   #d#mwg","   #dm#gg","    #mh##","    #dmgg","     #dmm","      ##d","        #"],
	["    #####","   #hhggg","   #md###","   #md#ww","   #md#gh","  ##mm#gg"," #hmdd###"," #mmhgggg"," #dmmddmm"," #m##hwww"," #md#gggg","  ##m####","    #mggg","     ####"],
	["        #","       #g","      #mh","    ##hmm","   #dmggg","  #md####"," #mg#hwww"," #dm#gggg","  #dm####","   #mdmmm","    #g#hh","    #d#gg","     ####"],
	["    #    ","    ##  #","    #h##g","    #mghm","   #gmd##","   #md#ww","   #dm#gg","   #gmd##","   #hhgmm","    #mhgg","    #m#gg","    #d#mm","     # #d","        #"]
]
const PALETTES = [
	["492039","a33351","f55a65","ffa586"],["3c2b56","685780","bc8bc6","ffe1a4"],
	["13354b","246580","2abdc2","98f9df"],["38295c","7856a6","ba82ff","f1caff"],
	["5c2533","b43c2b","ff7628","ffce56"],["203b63","377eb5","61cef5","cefaff"]
]
const GEM = ["     ####","   ##hhgg","  #hggmmm"," #hgmmd#g"," #gmdd#hg","#gm#d#ggm","#md#g#mdm","#mdg#md#g","#dmg#dd#g","#md#mm#gm"," #d#mg#md"," #md#gdmd","  #ddmddm","   ##dddd","     ####"]

static func build(art):
	for k in range(6):
		var c = PALETTES[k]
		var colors = {"#":Color("130f1d"),"d":Color(c[0]),"m":Color(c[1]),"g":Color(c[2]),"h":Color(c[3]),"w":Color("fff5cb")}
		for f in range(4 if k<4 else 1):
			var rows = CORES[k] if k<4 else GEM
			var size = 28 if k<4 else 18
			var image = Image.create_empty(size,size,false,Image.FORMAT_RGBA8)
			var mid = size/2
			var beat = [0,1,2,1][f]
			for side in [-1,1]:
				var x0 = mid if side>0 else mid-1
				if k<4:
					for i in range(8):
						var x = x0+side*(5+i)
						var y = 11
						match k:
							0: y = 16-i-beat
							1: y = 12+i/3+beat
							2: y = 10+i/2-beat
							3: y = 9+i-beat*2
						var depth = [4,7,6,3][k]-i/3
						for dy in range(depth):
							image.set_pixel(x,y+dy,colors["#" if dy==0 or dy==depth-1 or i==7 else "h" if dy==1 else "m"])
						if k==2 and i in [2,6]:
							for j in range(5): image.set_pixel(x,y+j+4,colors["g" if j<4 else "#"])
				for r in range(rows.size()):
					var y = (size-rows.size())/2+r+(beat-1 if k<4 else 0)
					for col in range(rows[r].length()):
						var glyph = rows[r][col]
						if glyph!=" ": image.set_pixel(x0+side*(8-col),y,colors[glyph])
			var name = "foe%d_%d" % [k+8,f] if k<4 else "stone_%d" % k
			art[name] = ImageTexture.create_from_image(image)
