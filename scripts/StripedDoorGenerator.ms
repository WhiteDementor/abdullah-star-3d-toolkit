/* Abdullah Star 3D | Striped Door Generator v0.2
   Run via Scripting > Run Script. All inputs are millimetres.
   Prototype: not executed in 3ds Max during development.
   Existing-door mode fits the measured envelope; cabinet mode places a new
   front outside the chosen local depth face. One node per generated door.
*/
global ASStripUI
try (destroyDialog ASStripUI) catch ()

struct ASStripPlan (target, frame, lo, hi, front, depth, ribs, margin, mat, wire)
struct ASStripEngine
(
    fn axis tm idx =
    (
        local rows = #(tm.row1,tm.row2,tm.row3)
        local k = if idx > 3 then idx-3 else idx
        local v = rows[k]
        if (length v) < 0.000001 do throw "Zero-length local axis."
        v = normalize v
        if idx > 3 do v = -v
        v
    ),
    fn frameFor n wa ha =
    (
        local w = axis n.transform wa
        local h = axis n.transform ha
        if (abs (dot w h)) > 0.0001 do throw "Width and height axes must be perpendicular."
        local d = normalize (cross h w)
        h = normalize (cross w d)
        matrix3 w d h n.transform.row4
    ),
    fn parts n =
    (
        local out = #()
        local pending = #(n)
        while pending.count > 0 do
        (
            local q = pending[pending.count]
            deleteItem pending pending.count
            if isValidNode q do
            (
                if (not (isGroupHead q)) and (superClassOf q == GeometryClass) do append out q
                if (isGroupHead n) do (for child in q.children do append pending child)
            )
        )
        out
    ),
    fn targetsFrom candidates =
    (
        local out = #()
        for n in candidates do
        (
            if not (isValidNode n) do throw "Selection contains an invalid node."
            if not ((isGroupHead n) or (superClassOf n == GeometryClass)) do throw "Select geometry or closed groups only."
            local covered = false
            local p = n.parent
            while p != undefined do
            (
                if ((findItem candidates p) > 0) and (isGroupHead p) do covered = true
                p = p.parent
            )
            if not covered do appendIfUnique out n
        )
        out
    ),
    fn bounds n frame =
    (
        local pp = parts n
        if pp.count == 0 do throw ("No geometry in " + n.name)
        local lo = undefined
        local hi = undefined
        for q in pp do
        (
            local bb = nodeGetBoundingBox q frame
            if lo == undefined then (lo = copy bb[1]; hi = copy bb[2])
            else
            (
                for k = 1 to 3 do
                (
                    lo[k] = amin lo[k] bb[1][k]
                    hi[k] = amax hi[k] bb[2][k]
                )
            )
        )
        #(lo,hi,pp[1].material,pp[1].wirecolor)
    ),
    fn makePlan n wa ha positive cabinet keepDepth thick relief strip gap sideGap topGap bottomGap =
    (
        local frame = frameFor n wa ha
        local bb = bounds n frame
        local lo = bb[1]
        local hi = bb[2]
        local dep = if (cabinet or (not keepDepth)) then thick else (hi.y-lo.y)
        local front = if positive then hi.y else lo.y
        if cabinet do
        (
            lo.x += sideGap; hi.x -= sideGap
            lo.z += bottomGap; hi.z -= topGap
            front += (if positive then dep else -dep)
        )
        local w = hi.x-lo.x
        local h = hi.z-lo.z
        local tol = units.decodeValue "0.001mm"
        if (w <= tol or h <= tol or dep <= relief+tol) do throw (n.name + ": Invalid size or groove depth (must be less than thickness).")
        if (w+tol < strip) do throw (n.name + ": Door is narrower than the fixed strip width.")
        local count = (floor ((w+gap+tol)/(strip+gap))) as integer
        if count > 500 do throw (n.name + ": More than 500 strips. Increase the strip width or gap.")
        if count < 1 do throw (n.name + ": No strip fits.")
        local margin = amax 0.0 ((w-count*strip-(count-1)*gap)*0.5)
        ASStripPlan target:n frame:frame lo:lo hi:hi front:front depth:dep ribs:count margin:margin mat:bb[3] wire:bb[4]
    ),
    -- Each cross-section boundary has a front, groove and back vertex at
    -- both top and bottom. Adjacent segments share their vertex indices.
    fn vi boundary level top = ((boundary-1)*6 + (level-1)*2 + (if top then 2 else 1)),
    fn quad faces a b c d flip =
    (
        if flip then (append faces [c,b,a]; append faces [c,a,d])
        else (append faces [a,b,c]; append faces [a,c,d])
    ),
    fn buildDoor plan positive strip gap relief copyMat =
    (
        local xs = #(plan.lo.x)
        local raised = #()
        local tol = units.decodeValue "0.001mm"
        local x = plan.lo.x
        if plan.margin > tol do (x += plan.margin; append xs x; append raised false)
        for i = 1 to plan.ribs do
        (
            x += strip; append xs x; append raised true
            if i < plan.ribs do (x += gap; append xs x; append raised false)
        )
        if plan.hi.x-x > tol then (append xs plan.hi.x; append raised false)
        else xs[xs.count] = plan.hi.x
        local verts = #()
        local faces = #()
        local sgn = if positive then -1.0 else 1.0
        for xx in xs do
        (
            for dd in #(0.0,relief,plan.depth) do
            (
                local yy = plan.front + sgn*dd
                append verts [xx,yy,plan.lo.z]
                append verts [xx,yy,plan.hi.z]
            )
        )
        for i = 1 to raised.count do
        (
            local j = i+1
            -- base prism: bottom, top, rear; recessed front only in grooves
            quad faces (vi i 2 false) (vi i 3 false) (vi j 3 false) (vi j 2 false) positive
            quad faces (vi i 2 true) (vi j 2 true) (vi j 3 true) (vi i 3 true) positive
            quad faces (vi j 3 false) (vi i 3 false) (vi i 3 true) (vi j 3 true) positive
            if i == 1 do quad faces (vi i 3 false) (vi i 2 false) (vi i 2 true) (vi i 3 true) positive
            if i == raised.count do quad faces (vi j 2 false) (vi j 3 false) (vi j 3 true) (vi j 2 true) positive
            if raised[i] then
            (
                quad faces (vi i 1 false) (vi i 2 false) (vi j 2 false) (vi j 1 false) positive
                quad faces (vi i 1 true) (vi j 1 true) (vi j 2 true) (vi i 2 true) positive
                quad faces (vi i 1 false) (vi j 1 false) (vi j 1 true) (vi i 1 true) positive
                local leftExposed = if i == 1 then true else not raised[i-1]
                if leftExposed do quad faces (vi i 2 false) (vi i 1 false) (vi i 1 true) (vi i 2 true) positive
                local rightExposed = if i == raised.count then true else not raised[j]
                if rightExposed do quad faces (vi j 1 false) (vi j 2 false) (vi j 2 true) (vi j 1 true) positive
            )
            else quad faces (vi i 2 false) (vi j 2 false) (vi j 2 true) (vi i 2 true) positive
        )
        local node = undefined
        try
        (
            node = mesh vertices:verts faces:faces
            node.name = uniqueName (plan.target.name + "_Striped")
            in coordsys world (node.transform = plan.frame)
            -- Remove unused profile vertices; hide triangulation diagonals.
            meshop.deleteIsoVerts node
            for f = 1 to node.numfaces by 2 do
            (
                setEdgeVis node f 3 false
                setEdgeVis node (f+1) 1 false
                setFaceMatID node f 1
                setFaceMatID node (f+1) 1
                setFaceSmoothGroup node f 0
                setFaceSmoothGroup node (f+1) 0
            )
            update node
            node.wirecolor = plan.wire
            if copyMat do node.material = plan.mat
            -- Local box UVW mapping; editable by the user after creation.
            local uv = UVWMap()
            uv.maptype = 4
            uv.width = plan.hi.x-plan.lo.x
            uv.length = plan.depth
            uv.height = plan.hi.z-plan.lo.z
            addModifier node uv
            node
        )
        catch
        (
            if isValidNode node do try (delete node) catch ()
            throw()
        )
    )
)
global ASStripCore = ASStripEngine()

rollout ASStripUI "Abdullah Star | Striped Door Generator" width:400 height:470
(
    local targets = #()
    label header "STRIPED DOOR GENERATOR  |  v0.2" pos:[15,12] width:370
    groupBox g1 "1. Targets" pos:[10,38] width:380 height:100
    radioButtons mode "" labels:#("Existing doors","Cabinet bodies") columns:2 default:1 pos:[20,58]
    button load "Load selected objects" pos:[20,83] width:190 height:25
    label loaded "0 loaded" pos:[225,89] width:145
    checkbox hideOld "Hide original doors after generation" pos:[20,112] checked:true
    groupBox g2 "2. Local orientation" pos:[10,145] width:380 height:77
    dropdownList wa "Width" items:#("+X","+Y","+Z","-X","-Y","-Z") selection:1 pos:[20,165] width:100
    dropdownList ha "Height" items:#("+X","+Y","+Z","-X","-Y","-Z") selection:3 pos:[138,165] width:100
    checkbox positive "Front = +Depth" pos:[251,184] checked:false
    groupBox g3 "3. Pattern (mm)" pos:[10,229] width:380 height:105
    spinner strip "Strip width" pos:[20,250] width:172 fieldwidth:64 range:[0.1,1000,20] type:#float scale:0.1
    spinner gap "Groove width" pos:[208,250] width:172 fieldwidth:64 range:[0.1,1000,5] type:#float scale:0.1
    spinner relief "Groove depth" pos:[20,279] width:172 fieldwidth:64 range:[0.1,100,3] type:#float scale:0.1
    spinner thick "Thickness" pos:[208,279] width:172 fieldwidth:64 range:[0.2,200,18] type:#float scale:0.1 enabled:false
    checkbox keepDepth "Match original thickness" pos:[20,307] checked:true
    checkbox copyMat "Copy material" pos:[252,307] checked:true
    groupBox g4 "4. Cabinet mode clearances (mm per edge)" pos:[10,341] width:380 height:54
    spinner sideGap "Sides" pos:[20,363] width:110 fieldwidth:52 range:[0,100,3] type:#float enabled:false
    spinner topGap "Top" pos:[143,363] width:110 fieldwidth:52 range:[0,100,3] type:#float enabled:false
    spinner bottomGap "Bottom" pos:[266,363] width:110 fieldwidth:52 range:[0,100,3] type:#float enabled:false
    button preview "Calculate pattern" pos:[10,403] width:150 height:30
    button generate "GENERATE DOORS" pos:[169,403] width:221 height:30
    label status "Load your selection to begin." pos:[12,444] width:380 height:20

    fn refreshControls =
    (
        local cab = mode.state == 2
        hideOld.enabled = not cab
        keepDepth.enabled = not cab
        thick.enabled = cab or (not keepDepth.checked)
        sideGap.enabled = cab; topGap.enabled = cab; bottomGap.enabled = cab
    )
    fn plansForUI =
    (
        if targets.count == 0 do throw "Load at least one target first."
        local mm = units.decodeValue "1mm"
        local plans = #()
        for n in targets do
        (
            if not (isValidNode n) do throw "A loaded object was deleted. Reload the selection."
            append plans (ASStripCore.makePlan n wa.selection ha.selection positive.checked (mode.state == 2) keepDepth.checked (thick.value*mm) (relief.value*mm) (strip.value*mm) (gap.value*mm) (sideGap.value*mm) (topGap.value*mm) (bottomGap.value*mm))
        )
        plans
    )
    on mode changed state do refreshControls()
    on keepDepth changed state do refreshControls()
    on load pressed do
    (
        try
        (
            targets = ASStripCore.targetsFrom (selection as array)
            loaded.text = (targets.count as string) + " loaded"
            status.text = "Ready. Check orientation and pattern."
        )
        catch (targets = #(); loaded.text = "0 loaded"; messageBox (getCurrentException() as string) title:"Striped Door Generator")
    )
    on preview pressed do
    (
        try
        (
            local plans = plansForUI()
            local mm = units.decodeValue "1mm"
            local report = "Width x Height (mm) | Strips | Edge margin\n\n"
            for p in plans do
            (
                report += p.target.name + ": " + (formattedPrint ((p.hi.x-p.lo.x)/mm) format:".1f") + " x " + (formattedPrint ((p.hi.z-p.lo.z)/mm) format:".1f") + " | " + (p.ribs as string) + " | " + (formattedPrint (p.margin/mm) format:".2f") + " mm\n"
            )
            messageBox report title:"Striped Door - Pattern calculation"
        )
        catch (messageBox (getCurrentException() as string) title:"Striped Door Generator")
    )
    on generate pressed do
    (
        local made = #()
        local originals = #()
        local oldSelection = selection as array
        try
        (
            local plans = plansForUI()
            local mm = units.decodeValue "1mm"
            undo "Abdullah Star - Generate Striped Doors" on
            (
                with redraw off
                (
                    try
                    (
                        for p in plans do append made (ASStripCore.buildDoor p positive.checked (strip.value*mm) (gap.value*mm) (relief.value*mm) copyMat.checked)
                        if mode.state == 1 and hideOld.checked do
                        (
                            for p in plans do
                            (
                                for n in (ASStripCore.parts p.target) where not n.isHidden do appendIfUnique originals n
                                if not p.target.isHidden do appendIfUnique originals p.target
                            )
                            for n in originals do hide n
                        )
                        select made
                    )
                    catch
                    (
                        for n in made where isValidNode n do try (delete n) catch ()
                        for n in originals where isValidNode n do try (unhide n) catch ()
                        try (select (for n in oldSelection where isValidNode n collect n)) catch ()
                        throw()
                    )
                )
            )
            status.text = (made.count as string) + " door(s) generated. Ctrl+Z to undo."
            targets = #(); loaded.text = "0 loaded"
        )
        catch (status.text = "Generation failed. Check the settings."; messageBox (getCurrentException() as string) title:"Striped Door Generator")
        redrawViews()
    )
)
createDialog ASStripUI
