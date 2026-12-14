/*
  Abdullah Star 3D - Cabinet Door Replacer 0.1 (prototype)
  Target: 3ds Max 2020 / 2022, standard geometry and geometry groups.
  Run: Scripting > Run Script. Read README.md before first use.

  Whole-door scaling: frames, grooves and bevels scale with the door.
  Source geometry is evaluated to independent Editable Mesh results.
  Original doors are hidden, not deleted. One Undo covers the batch.
  Numeric size fields are centimetres, regardless of scene display units.
  This prototype has not been executed inside 3ds Max in its authoring environment.
*/

global ASDR_Dialog
try (destroyDialog ASDR_Dialog) catch ()

struct ASDR_Capture (pieces = #(), lower, upper)

struct ASDR_Engine
(
    fn canPick n =
    (
        if not isValidNode n then false
        else ((isGroupHead n) or (superClassOf n == GeometryClass))
    ),

    fn family n =
    (
        local result = #()
        if isGroupHead n then
        (
            local pending = #(n)
            while pending.count > 0 do
            (
                local q = pending[pending.count]
                deleteItem pending pending.count
                appendIfUnique result q
                for child in q.children do append pending child
            )
        )
        else append result n
        result
    ),

    fn geometryOf n =
    (
        for q in (family n) where ((not isGroupHead q) and (superClassOf q == GeometryClass)) collect q
    ),

    fn normalizeTargets candidates =
    (
        local result = #()
        for n in candidates do
        (
            if not (canPick n) do throw "Select only door geometry or door groups."
            local covered = false
            local parentNode = n.parent
            while parentNode != undefined do
            (
                if ((findItem candidates parentNode) > 0 and isGroupHead parentNode) do covered = true
                parentNode = parentNode.parent
            )
            if not covered do appendIfUnique result n
        )
        result
    ),

    fn axisVector tm choice =
    (
        local rows = #(tm.row1, tm.row2, tm.row3)
        local index = if choice > 3 then choice - 3 else choice
        local v = rows[index]
        if (length v) < 0.0000001 do throw "A door has a zero-scale transform."
        v = normalize v
        if choice > 3 do v = -v
        v
    ),

    fn doorFrame n widthAxis heightAxis =
    (
        local tm = n.transform
        local w = axisVector tm widthAxis
        local h = axisVector tm heightAxis
        if (abs (dot w h)) > 0.0001 do
            throw ("Width and height axes must be different and perpendicular: " + n.name)
        local d = normalize (cross h w)
        h = normalize (cross w d)
        matrix3 w d h tm.row4
    ),

    fn release cap =
    (
        if cap != undefined do
        (
            for piece in cap.pieces do try (delete piece[1]) catch ()
            cap.pieces = #()
        )
    ),

    -- Mesh vertices are read in object space and measured in a door frame.
    -- Measuring the evaluated vertices avoids a world-axis bounding box fit.
    fn capture n frame keepMeshes:false =
    (
        local result = ASDR_Capture pieces:#() lower:undefined upper:undefined
        local activeMesh = undefined
        try
        (
            local parts = geometryOf n
            if parts.count == 0 do throw ("No door geometry found in " + n.name)
            local inverseFrame = inverse frame
            for part in parts do
            (
                activeMesh = snapshotAsMesh part
                if (activeMesh.numverts == 0 or activeMesh.numfaces == 0) do
                    throw ("Door geometry must have vertices and faces: " + part.name)
                local toDoor = part.objectTransform * inverseFrame
                for index = 1 to activeMesh.numverts do
                (
                    local p = (getVert activeMesh index) * toDoor
                    if result.lower == undefined then
                    (
                        result.lower = copy p
                        result.upper = copy p
                    )
                    else
                    (
                        for component = 1 to 3 do
                        (
                            if p[component] < result.lower[component] do result.lower[component] = p[component]
                            if p[component] > result.upper[component] do result.upper[component] = p[component]
                        )
                    )
                    if keepMeshes do setVert activeMesh index p
                )
                if keepMeshes then
                (
                    -- Compensate for mirrored object transforms when baking them.
                    if (dot (cross toDoor.row1 toDoor.row2) toDoor.row3) < 0 do
                    (
                        local allFaces = #{1..activeMesh.numfaces}
                        meshop.flipNormals activeMesh allFaces
                    )
                    update activeMesh
                    append result.pieces #(activeMesh, part.material, part.wirecolor, part.name)
                    activeMesh = undefined
                )
                else
                (
                    delete activeMesh
                    activeMesh = undefined
                )
            )
        )
        catch
        (
            local reason = getCurrentException()
            if activeMesh != undefined do try (delete activeMesh) catch ()
            release result
            throw reason
        )
        result
    ),

    fn ensureVolume cap labelText =
    (
        local size = cap.upper - cap.lower
        local tolerance = (units.decodeValue "0.001mm")
        if (size.x <= tolerance or size.y <= tolerance or size.z <= tolerance) do
            throw (labelText + " must have non-zero width, height and depth.")
        size
    ),

    -- anchor: 1 = lower face, 2 = centre, 3 = upper face.
    fn anchoredLower lower upper desired anchor =
    (
        case anchor of
        (
            1: lower
            2: ((lower + upper - desired) * 0.5)
            3: (upper - desired)
        )
    ),

    fn replaceDoors source targets sourceW sourceH targetW targetH deltaCM exactHeightCM keepSourceDepth anchors originalMaterial =
    (
        if not isValidNode source do throw "Pick the replacement door design first."
        if targets.count == 0 do throw "Load at least one existing door."
        local sourceFamily = family source
        for target in targets do
        (
            if not isValidNode target do throw "A loaded door no longer exists. Load the selection again."
            for n in (family target) do
                if (findItem sourceFamily n) > 0 do throw "The replacement design cannot also be a target door."
        )

        local template = undefined
        local prepared = #()
        local results = #()
        local created = #()
        local originals = #()
        local hiddenBefore = #()
        local failure = undefined
        local oldSelection = selection as array
        local centimetre = units.decodeValue "1cm"
        local offsets = deltaCM * centimetre
        local tolerance = units.decodeValue "0.001mm"
        try
        (
            template = capture source (doorFrame source sourceW sourceH) keepMeshes:true
            local sourceSize = ensureVolume template "Replacement design"

            -- Validate every target before making scene changes.
            for target in targets do
            (
                local targetFrame = doorFrame target targetW targetH
                local measured = capture target targetFrame
                local desired = ensureVolume measured target.name
                if exactHeightCM != undefined do desired.z = exactHeightCM * centimetre
                if keepSourceDepth do desired.y = sourceSize.y
                desired += offsets
                if (desired.x <= tolerance or desired.y <= tolerance or desired.z <= tolerance) do
                    throw ("The size settings produce a zero or negative dimension for " + target.name)
                local newLower = [0,0,0]
                for component = 1 to 3 do
                    newLower[component] = anchoredLower measured.lower[component] measured.upper[component] desired[component] anchors[component]
                local oldParts = geometryOf target
                local targetMaterial = oldParts[1].material
                append prepared #(target, targetFrame, desired, newLower, targetMaterial)
                for n in (family target) do
                (
                    if (findItem originals n) == 0 do
                    (
                        append originals n
                        append hiddenBefore n.isHidden
                    )
                )
            )

            undo "Abdullah Star - Replace Cabinet Doors" on
            (
                with animate off
                (
                    with redraw off
                    (
                        try
                        (
                            for plan in prepared do
                            (
                                local target = plan[1]
                                local targetFrame = plan[2]
                                local desired = plan[3]
                                local lower = plan[4]
                                local ratios = [desired.x/sourceSize.x, desired.y/sourceSize.y, desired.z/sourceSize.z]
                                local newParts = #()
                                for piece in template.pieces do
                                (
                                    -- Copy before editing: source caches and scene geometry stay untouched.
                                    local working = copy piece[1]
                                    try
                                    (
                                        for index = 1 to working.numverts do
                                        (
                                            local q = (getVert working index) - template.lower
                                            local fitted = [q.x*ratios.x, q.y*ratios.y, q.z*ratios.z] + lower
                                            setVert working index fitted
                                        )
                                        update working
                                        local replacement = mesh mesh:working
                                        append created replacement
                                        replacement.transform = targetFrame
                                        replacement.name = uniqueName (target.name + "_NEW_")
                                        replacement.material = if originalMaterial then plan[5] else piece[2]
                                        replacement.wirecolor = piece[3]
                                        setUserProp replacement "ASDR_OriginalDoor" target.name
                                        setUserProp replacement "ASDR_Version" "0.1"
                                        update replacement
                                        append newParts replacement
                                        delete working
                                        working = undefined
                                    )
                                    catch
                                    (
                                        local reason = getCurrentException()
                                        if working != undefined do try (delete working) catch ()
                                        throw reason
                                    )
                                )
                                local newRoot = newParts[1]
                                if newParts.count > 1 do
                                (
                                    newRoot = group newParts name:(uniqueName (target.name + "_NEW_"))
                                    append created newRoot
                                    -- Give the group the target's frame without moving its parts.
                                    local partTransforms = for n in newParts collect n.transform
                                    newRoot.transform = targetFrame
                                    for index = 1 to newParts.count do newParts[index].transform = partTransforms[index]
                                )
                                append results newRoot
                            )
                            -- Commit only after every replacement was successfully built.
                            for n in originals do hide n
                            select results
                        )
                        catch
                        (
                            failure = getCurrentException()
                            for index = created.count to 1 by -1 do
                                if isValidNode created[index] do try (delete created[index]) catch ()
                            for index = 1 to originals.count do
                                if (isValidNode originals[index] and not hiddenBefore[index]) do try (unhide originals[index]) catch ()
                            select (for n in oldSelection where isValidNode n collect n)
                        )
                    )
                )
            )
            if failure != undefined do throw failure
        )
        catch
        (
            local reason = getCurrentException()
            release template
            throw reason
        )
        release template
        redrawViews()
        results
    )
)

global ASDR_Core = ASDR_Engine()

rollout ASDR_Dialog "Abdullah Star | Door Replacer 0.1" width:420 height:675
(
    local replacementSource = undefined
    local targets = #()

    label title "CABINET DOOR REPLACER" pos:[18,12] width:385 height:20
    label intro "Fit a new design to one door or a batch of doors." pos:[18,35] width:385

    groupBox sourceGroup "1. Replacement design" pos:[10,62] width:400 height:80
    pickbutton pickSource "Pick new door design" pos:[22,85] width:375 height:24 autoDisplay:true filter:ASDR_Core.canPick
    label sourceTip "Pick one object or a closed group containing one complete door." pos:[22,115] width:375

    groupBox targetGroup "2. Existing doors" pos:[10,150] width:400 height:78
    button loadSelection "Load selected door(s)" pos:[22,174] width:200 height:25
    label targetCount "0 doors loaded" pos:[238,179] width:155

    groupBox axisGroup "3. Door axes (LOCAL axes of the picked objects)" pos:[10,237] width:400 height:112
    label sourceAxes "New design" pos:[22,267] width:90
    label widthLabel "Width" pos:[126,251] width:105
    label heightLabel "Height" pos:[261,251] width:105
    dropdownlist sourceWidth "" pos:[121,266] width:120 items:#("+X", "+Y", "+Z", "-X", "-Y", "-Z") selection:1
    dropdownlist sourceHeight "" pos:[257,266] width:120 items:#("+X", "+Y", "+Z", "-X", "-Y", "-Z") selection:3
    label targetAxes "Existing doors" pos:[22,304] width:95
    dropdownlist targetWidth "" pos:[121,302] width:120 items:#("+X", "+Y", "+Z", "-X", "-Y", "-Z") selection:1
    dropdownlist targetHeight "" pos:[257,302] width:120 items:#("+X", "+Y", "+Z", "-X", "-Y", "-Z") selection:3

    groupBox sizeGroup "4. Size (all values below are CENTIMETRES)" pos:[10,359] width:400 height:135
    label offsetTip "Match each old door, then add or subtract:" pos:[22,383] width:375
    spinner addWidth "Width +/-" pos:[22,409] width:118 fieldwidth:52 range:[-10000,10000,0] type:#float scale:0.1
    spinner addHeight "Height +/-" pos:[153,409] width:118 fieldwidth:52 range:[-10000,10000,0] type:#float scale:0.1
    spinner addDepth "Depth +/-" pos:[284,409] width:110 fieldwidth:48 range:[-10000,10000,0] type:#float scale:0.1
    checkbox useHeight "Set height before offset:" pos:[22,440] width:200 checked:false
    spinner exactHeight "" pos:[240,439] width:145 fieldwidth:80 range:[0.001,10000,72] type:#float scale:0.1 enabled:false
    checkbox sourceThickness "Use new design's depth before offset" pos:[22,468] width:350 checked:false

    groupBox alignmentGroup "5. Keep aligned" pos:[10,504] width:400 height:73
    dropdownlist widthAnchor "" pos:[22,531] width:118 items:#("Left edge", "Width centre", "Right edge") selection:2
    dropdownlist depthAnchor "" pos:[153,531] width:118 items:#("Front (-depth)", "Depth centre", "Back (+depth)") selection:1
    dropdownlist heightAnchor "" pos:[284,531] width:110 items:#("Bottom", "Height centre", "Top") selection:2

    checkbox oldMaterial "Use each original door's material (first mesh)" pos:[22,587] width:375 checked:false
    button replaceButton "REPLACE DOORS" pos:[22,613] width:375 height:29
    label status "Whole-door scaling. Originals are kept hidden. Ctrl+Z to undo." pos:[15,649] width:395 height:18

    on pickSource picked obj do
    (
        replacementSource = obj
        status.text = "New design selected. Load the existing doors next."
    )

    on useHeight changed state do exactHeight.enabled = state

    on loadSelection pressed do
    (
        try
        (
            targets = ASDR_Core.normalizeTargets (selection as array)
            targetCount.text = (targets.count as string) + " doors loaded"
            status.text = "Match mode: leave every offset at 0 for the same dimensions."
        )
        catch
        (
            targets = #()
            targetCount.text = "0 doors loaded"
            messageBox (getCurrentException() as string) title:"Door Replacer"
        )
    )

    on replaceButton pressed do
    (
        replaceButton.enabled = false
        try
        (
            local heightCM = if useHeight.checked then exactHeight.value else undefined
            local deltaCM = [addWidth.value, addDepth.value, addHeight.value]
            local anchors = #(widthAnchor.selection, depthAnchor.selection, heightAnchor.selection)
            local newDoors = ASDR_Core.replaceDoors replacementSource targets sourceWidth.selection sourceHeight.selection targetWidth.selection targetHeight.selection deltaCM heightCM sourceThickness.checked anchors oldMaterial.checked
            targets = #()
            targetCount.text = "0 doors loaded"
            status.text = (newDoors.count as string) + " door(s) replaced. Original doors hidden. Ctrl+Z to undo."
        )
        catch
        (
            status.text = "No replacement completed. Check the message and settings."
            messageBox (getCurrentException() as string) title:"Door Replacer"
        )
        replaceButton.enabled = true
    )
)

createDialog ASDR_Dialog
