<#
====================================================================================================
Copyright (c) 2024 MapAcademy. All rights reserved.

 

This software and its associated documentation files (the "Software") are the

proprietary property of MapAcademy and are protected by copyright law.

 

The Software is provided to you under the terms of the MapAcademy End User

License Agreement (the "License"). You may use, copy, distribute, and modify

the Software solely in accordance with the terms of the License.

 

BY USING THE SOFTWARE, YOU AGREE TO BE BOUND BY THE TERMS OF THE LICENSE.

IF YOU DO NOT AGREE TO THE TERMS OF THE LICENSE, DO NOT USE THE SOFTWARE.

 

The Software is distributed on an "AS IS" basis, WITHOUT WARRANTY OF ANY KIND,

either express or implied, including without limitation any warranties of

MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, or NON-INFRINGEMENT.

For more details, please refer to the MapAcademy End User License Agreement.
====================================================================================================
#>

using { /Fortnite.com/Characters }
using { /Fortnite.com/Devices }
using { /Fortnite.com/Devices/CreativeAnimation }
using { /Fortnite.com/Devices/CreativeAnimation/InterpolationTypes }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Assets }
using { /Verse.org/Colors }
using { /Verse.org/Colors/NamedColors }
using { /Verse.org/Concurrency }
using { /Verse.org/Random }
using { /Verse.org/Simulation }
using { /Verse.org/Simulation/Tags }
using { /UnrealEngine.com/Temporary/Diagnostics }

#INCLUDES VARIOUS REUSABLE CLASSES AND FUNCTIONS USED IN OTHER DEVICES

#Univeral Tags
PlayerSpawnerTag := class(tag){}

MasterAssets := module:
    Text_Banner_Materials<public> := module:
        Font_Sheets<public> := module:


#Univeral Tooltips
TT_ShowLogs<localizes>:message = "If enabled, information in this device will be displayed. Used for debugging purposes."
TT_ResourceManager<localizes>:message = "The Resource Manager Verse Device"
TT_Position<localizes>:message = "The position of this widget"


#Custom Text =========================================================================================================================================================
FontTextures : []texture = array{MasterAssets.Text_Banner_Materials.Font_Sheets.Font_Sheet_Impact}
StartIconTextures : []texture = array{}
EndIconTextures : []texture = array{}
BannerType := enum{Text_an_Numbers, Text, Numbers}
FaceCamera := enum{Face_Camera, Face_Camera_On_Axis}
MaterialType := enum{Regular, Advance_Controls}

#Allows for easier access to various folders
Text_Banner_Materials<public> := module:
    Font_Sheets<public> := module:
    Textures<public> := module:   
    Icons<public> := module:   
    
#A map of every possible character mapped to a number to be converted
LetterToNumberMap : [string]int = 
    map{" " => 0, "A" => 1,"a" => 1, "B" => 2,"b" => 2, "C" => 3, "c" => 3,"D" => 4,"d" => 4,"E" => 5,"e" => 5,
        "F" => 6,"f" => 6, "G" => 7,"g" => 7, "H" => 8, "h" => 8,"I" => 9,"i" => 9,"J" => 10,"j" => 10,
        "K" => 11, "k" => 11, "L" => 12,"l" => 12, "M" => 13, "m" => 13,"N" => 14,"n" => 14,"O" => 15,"o" => 15,
        "P" => 16,"p" => 16, "Q" => 17,"q" => 17, "R" => 18, "r" => 18,"S" => 19,"s" => 19,"T" => 20,"t" => 20,
        "U" => 21,"u" => 21, "V" => 22,"v" => 22, "W" => 23, "w" => 23,"X" => 24,"x" => 24,"Y" => 25,"y" => 25,
        "Z" => 26,"z" => 26, "0" => 27, "1" => 28, "2" => 29, "3" => 30, "4" => 31, "5" => 32, "6" => 33, 
        "7" => 34, "8" => 35, "9" => 36, "!" => 37, "?" => 38, "." => 39, "," => 40, ":" => 41, "$" => 42, "/" => 43,
        "+" => 44, "%" => 45, "%" => 46, "*" => 47, "-" => 48
    }

#Options for controlling a text banner
TT_Font_Texture_Index<localizes>:message = "The index of the font image for this text. To add images, find the 'FontTextures' array."
TT_First_Line_Letter_Colour<localizes>:message = "The color of the first line in this text."
TT_Second_Line_Letter_Colour<localizes>:message = "The color of the second line in this text."
TT_Third_Line_Letter_Colour<localizes>:message = "The color of the third line in this text."
TT_Emissive_Intensity<localizes>:message = "The intensity of the emissive color in this text."
TT_First_Line_Icon_Before_Text<localizes>:message = "The index of the first line image for this text. If enabled, will add an image to the start of this line. To add images, find the 'StartIconTextures' array."
TT_First_Line_Icon_After_Text<localizes>:message = "The index of the first line image for this text. If enabled, will add an image to the end of this line. To add images, find the 'EndIconTextures' array."
TT_Second_Line_Icon_Before_Text<localizes>:message = "The index of the second line image for this text. If enabled, will add an image to the start of this line. To add images, find the 'StartIconTextures' array."
TT_Second_Line_Icon_After_Text<localizes>:message = "The index of the second line image for this text. If enabled, will add an image to the end of this line. To add images, find the 'EndIconTextures' array."
TT_Third_Line_Icon_Before_Text<localizes>:message = "The index of the third line image for this text. If enabled, will add an image to the start of this line. To add images, find the 'StartIconTextures' array."
TT_Third_Line_Icon_After_Text<localizes>:message = "The index of the third line image for this text. If enabled, will add an image to the end of this line. To add images, find the 'EndIconTextures' array."
TT_Camera_Facing<localizes>:message = "If enabled, this text will face the players camera."
TT_Hover<localizes>:message = "If enabled, this text will hover up and down."
TT_Hover_Height<localizes>:message = "The distance the text will hover."
TT_Hover_Speed<localizes>:message = "The speed at which the text will hover."
Text_Banner<public> := class<concrete>:
    @editable{ToolTip := TT_Font_Texture_Index} Font_Texture_Index : int = 0
    @editable{ToolTip := TT_First_Line_Letter_Colour} First_Line_Letter_Colour : color = color{R:=0.0, G:=0.0, B:=0.0}
    @editable{ToolTip := TT_Second_Line_Letter_Colour} Second_Line_Letter_Colour : color = color{R:=0.0, G:=0.0, B:=0.0}
    @editable{ToolTip := TT_Third_Line_Letter_Colour} Third_Line_Letter_Colour : color = color{R:=0.0, G:=0.0, B:=0.0}
    @editable Fourth_Line_Letter_Colour : color = color{R:=0.0, G:=0.0, B:=0.0}
    @editable Fifth_Line_Letter_Colour : color = color{R:=0.0, G:=0.0, B:=0.0}
    @editable{ToolTip := TT_Emissive_Intensity} Emissive_Intensity : float = 0.5
    @editable{ToolTip := TT_First_Line_Icon_Before_Text} First_Line_Icon_Before_Text : int = -1
    @editable{ToolTip := TT_First_Line_Icon_After_Text} First_Line_Icon_After_Text : int = -1
    @editable{ToolTip := TT_Second_Line_Icon_Before_Text} Second_Line_Icon_Before_Text : int = -1
    @editable{ToolTip := TT_Second_Line_Icon_After_Text} Second_Line_Icon_After_Text : int = -1
    @editable{ToolTip := TT_Third_Line_Icon_Before_Text} Third_Line_Icon_Before_Text : int = -1
    @editable{ToolTip := TT_Third_Line_Icon_After_Text} Third_Line_Icon_After_Text : int = -1
    @editable{ToolTip := TT_Camera_Facing} Camera_Facing : FaceCamera = FaceCamera.Face_Camera_On_Axis
    @editable{ToolTip := TT_Hover} Hover : logic = true
    @editable{ToolTip := TT_Hover_Height} Hover_Height : float = 5.0
    @editable{ToolTip := TT_Hover_Speed} Hover_Speed : float = 0.2
    
#Converts a color to an RGB
LinearColorToSRGB(Color : color) : color=
    SRGB := MakeSRGBFromColor(Color)
    return color:
        R := Pow(SRGB(0),2.2),
        G := Pow(SRGB(1),2.2),
        B := Pow(SRGB(2),2.2)

#For Splitting Text Strings into Arrays 
(Input: string).Split(Delimeter: string)<transacts>: []string =
    if. Delimeter.Length = 0 then. return for. Char : Input do. ToString(Char)
    var Result: []string = array{}
    var Start: int = 0
    var End: int = 0
    if. Input.Length > 0 then. loop:
        if:
            InputSlice := Input.Slice[End, End + Delimeter.Length]
            InputSlice = Delimeter
            ResultSlice := Input.Slice[Start, End]
        then:
            set Result += array{ResultSlice}
            set End += Delimeter.Length - 1
            set Start = End + 1
    
        set End += 1
    
        if. End = Input.Length then. break
    
    if:
        Start <= Input.Length - 1
        RemainingSlice := Input.Slice[Start]
    then. set Result += array{RemainingSlice}
    return Result
                
#Assigns parameters to a custom material based on the settings provided
AssignParameters(Mat : MasterAssets.Text_Banner_Materials.M_Text_Banner_Letters , Text : string , BannerDisplaySettings : Text_Banner , Line : int, ?OverrideColor : ?color = false) : void=
    FirstStringToSplit := Text.Split("")
    set Mat.Letter_Index_01 = 0.0
    set Mat.Letter_Index_02 = 0.0
    set Mat.Letter_Index_03 = 0.0
    set Mat.Letter_Index_04 = 0.0
    set Mat.Letter_Index_05 = 0.0
    set Mat.Letter_Index_06 = 0.0
    set Mat.Letter_Index_07 = 0.0
    set Mat.Letter_Index_08 = 0.0
    set Mat.Letter_Index_09 = 0.0
    set Mat.Letter_Index_10 = 0.0
    set Mat.Letter_Index_11 = 0.0
    set Mat.Letter_Index_12 = 0.0

    for(idx -> Character : FirstStringToSplit , NumberValue := LetterToNumberMap[Character]):
        set Mat.Letter_Amount = Clamp((FirstStringToSplit.Length*1.0),0.0,12.0)
        CorrectColor := if(Line = 1){BannerDisplaySettings.First_Line_Letter_Colour} else if(Line = 2){BannerDisplaySettings.Second_Line_Letter_Colour} else if(Line = 3){BannerDisplaySettings.Third_Line_Letter_Colour} else if(Line = 4){BannerDisplaySettings.Fourth_Line_Letter_Colour} else if(Line = 5){BannerDisplaySettings.Fifth_Line_Letter_Colour} else{color{}}
        set Mat.Main_Colour = if(NewColor := OverrideColor?){LinearColorToSRGB(NewColor)}else{LinearColorToSRGB(CorrectColor)}
        if(BannerDisplaySettings.Hover = true):
            set Mat.HoverHeight = BannerDisplaySettings.Hover_Height
            set Mat.HoverSpeed = BannerDisplaySettings.Hover_Speed
        if(BannerDisplaySettings.Hover = false):
            set Mat.HoverHeight = 0.0
            set Mat.HoverSpeed = 0.0

        if(idx = 0):
            set Mat.Letter_Index_01 = NumberValue*1.0
        if(idx = 1):
            set Mat.Letter_Index_02 = NumberValue*1.0
        if(idx = 2):
            set Mat.Letter_Index_03 = NumberValue*1.0
        if(idx = 3):
            set Mat.Letter_Index_04 = NumberValue*1.0
        if(idx = 4):
            set Mat.Letter_Index_05 = NumberValue*1.0
        if(idx = 5):
            set Mat.Letter_Index_06 = NumberValue*1.0
        if(idx = 6):
            set Mat.Letter_Index_07 = NumberValue*1.0
        if(idx = 7):
            set Mat.Letter_Index_08 = NumberValue*1.0
        if(idx = 8):
            set Mat.Letter_Index_09 = NumberValue*1.0
        if(idx = 9):
            set Mat.Letter_Index_10 = NumberValue*1.0
        if(idx = 10):
            set Mat.Letter_Index_11 = NumberValue*1.0
        if(idx = 11):
            set Mat.Letter_Index_12 = NumberValue*1.0
        if(BannerDisplaySettings.Camera_Facing =  FaceCamera.Face_Camera):
            set Mat.Face_Camera = 1.0
            set Mat.Face_Camera_On_Axis_Only = 0.0
        if(BannerDisplaySettings.Camera_Facing =  FaceCamera.Face_Camera_On_Axis):
            set Mat.Face_Camera = 0.0
            set Mat.Face_Camera_On_Axis_Only = 1.0

        CorrectStartTexture := if(Line = 1){BannerDisplaySettings.First_Line_Icon_Before_Text} else if(Line = 2){BannerDisplaySettings.Second_Line_Icon_Before_Text} else if(Line = 3){BannerDisplaySettings.Third_Line_Icon_Before_Text} else{-1}
        CorrectEndTexture := if(Line = 1){BannerDisplaySettings.First_Line_Icon_After_Text} else if(Line = 2){BannerDisplaySettings.Second_Line_Icon_After_Text} else if(Line = 3){BannerDisplaySettings.Third_Line_Icon_After_Text} else{-1}
        if(FinalStartTexture := StartIconTextures[CorrectStartTexture]):


#General Helper Classes =========================================================================================================================================================

# Returns the same map with the provided index removed, returns option{false} otherwise
(Input:[t]u where t:subtype(comparable), u:type).WithRemovedKey(KeyToRemove:t)<transacts>:?[t]u = 
    var NewMap:[t]u = map{}
    var FoundIndex:logic = false
    
    for (Key -> Value : Input):
        if(Key = KeyToRemove):
            set FoundIndex = true
        else:
            set NewMap = ConcatenateMaps(NewMap, map{Key => Value})

    if(FoundIndex?) then option{NewMap} else (__ :?[t]u = false)

#Adds two transforms together
AddTransforms(Transform1 : transform , Transform2 : transform) : transform =
    NewTransform : transform = transform{
        Translation := Transform1.Translation + Transform2.Translation 
        Rotation := Transform1.Rotation.RotateBy(Transform2.Rotation)
        Scale := Transform1.Scale * Transform2.Scale
    }

#Returns the absolute value of a vector
(InVector:vector3).Abs()<suspends> : vector3 =
    NewVector : vector3 = vector3{
        X := Abs(InVector.X)
        Y := Abs(InVector.Y)
        Z := Abs(InVector.Z)
    }

#Disposes a prop after a set duration
DisposePropAfterDuration(PropToDispose : creative_prop , WaitTime : float)<suspends> : void=
    Sleep(WaitTime)
    if(PropToDispose.IsValid[]):
        PropToDispose.Dispose()

#UI Helper Classes =========================================================================================================================================================

#A custom class that allows for creation of canvas slots within a creative device
CanvasPosition:= class<concrete>():
    @editable AnchorX : type{_X : float where _X >= 0.0, _X <= 1.0} = 0.0
    @editable AnchorY : type{_X : float where _X >= 0.0, _X <= 1.0} = 0.0
    @editable Left : float = 0.0
    @editable Top : float = 0.0
    @editable Right : float = 0.0
    @editable Bottom : float = 0.0
    @editable Allignment : vector2 = vector2{}
    @editable ZOrder : type{_X : int where _X >= 0, _X <= 2147483647} = 0
    MaybeLeft : ?float = false
    MaybeTop : ?float = false
    MaybeRight : ?float = false
    MaybeBottom : ?float = false
    MaybeAllignment : ?vector2 = false
    MaybeZOrder : ?type{_X : int where _X >= 0, _X <= 2147483647} = false

    #Function to create and return a new canvas slot using the Canvas Positions settings
    MakeCanvasSlot(Widget : widget , MaybePos : ?CanvasPosition) : canvas_slot=
        var FinalLeft : float = Left
        var FinalTop : float = Top
        var FinalRight : float = Right
        var FinalBottom : float = Bottom
        var FinalAllignment : vector2 = Allignment
        var FinalZOrder : type{_X : int where _X >= 0, _X <= 2147483647} = ZOrder
        if(UpdatedPos := MaybePos?):
            if(NewLeft := UpdatedPos.MaybeLeft?){set FinalLeft = NewLeft}
            if(NewRight := UpdatedPos.MaybeRight?){set FinalRight = NewRight}
            if(NewTop := UpdatedPos.MaybeTop?){set FinalTop = NewTop}
            if(NewBottom := UpdatedPos.MaybeBottom?){set FinalBottom = NewBottom}
            if(NewAllignment := UpdatedPos.MaybeAllignment?){set FinalAllignment = NewAllignment}
            if(NewZOrder := UpdatedPos.MaybeZOrder?){set FinalZOrder = NewZOrder}
        canvas_slot:
            Anchors := anchors{Minimum := vector2{X := AnchorX,Y := AnchorY},Maximum := vector2{X := AnchorX,Y := AnchorY}}
            Offsets := margin{Left := FinalLeft , Top := FinalTop , Right := FinalRight , Bottom := FinalBottom}
            SizeToContent := false
            Alignment := FinalAllignment
            ZOrder := FinalZOrder
            Widget := Widget

    #Returns the margin from an option custom margin
    GetMargin(MaybeMargin : ?CustomMargin) : margin=
        var FinalLeft : float = Left
        var FinalTop : float = Top
        var FinalRight : float = Right
        var FinalBottom : float = Bottom
        if(UpdatedPos := MaybeMargin?):
            if(NewLeft := UpdatedPos.MaybeLeft?){set FinalLeft = NewLeft}
            if(NewRight := UpdatedPos.MaybeRight?){set FinalRight = NewRight}
            if(NewTop := UpdatedPos.MaybeTop?){set FinalTop = NewTop}
            if(NewBottom := UpdatedPos.MaybeBottom?){set FinalBottom = NewBottom}
        margin{
            Left := FinalLeft
            Top := FinalTop
            Right := FinalRight
            Bottom := FinalBottom
        }

    #Returns the canvas from an optional canvas, with the changed values
    GetCanvas(MaybeCanvas : ?CanvasPosition) : CanvasPosition=
        var FinalLeft : float = Left
        var FinalTop : float = Top
        var FinalRight : float = Right
        var FinalBottom : float = Bottom
        var FinalAllignment : vector2 = Allignment
        var FinalZOrder : type{_X : int where _X >= 0, _X <= 2147483647} = ZOrder
        if(UpdatedPos := MaybeCanvas?):
            if(NewLeft := UpdatedPos.MaybeLeft?){set FinalLeft = NewLeft}
            if(NewRight := UpdatedPos.MaybeRight?){set FinalRight = NewRight}
            if(NewTop := UpdatedPos.MaybeTop?){set FinalTop = NewTop}
            if(NewBottom := UpdatedPos.MaybeBottom?){set FinalBottom = NewBottom}
            if(NewAllignment := UpdatedPos.MaybeAllignment?){set FinalAllignment = NewAllignment}
            if(NewZOrder := UpdatedPos.MaybeZOrder?){set FinalZOrder = NewZOrder}
        CanvasPosition:
            AnchorX := AnchorX
            AnchorY := AnchorY
            Left := FinalLeft
            Top := FinalTop
            Right := FinalRight
            Bottom := FinalBottom
            Allignment := FinalAllignment
            ZOrder := FinalZOrder

#A way to add a custom margin without an entire canvas slot
CustomMargin := class():
    MaybeLeft : ?float = false
    MaybeTop : ?float = false
    MaybeRight : ?float = false
    MaybeBottom : ?float = false

#A button widget that can be placed on the UI
CanvasButtonWidget := class<concrete>(BaseButtonWidget) : 
    @editable{ToolTip := TT_Position} Position : CanvasPosition = CanvasPosition{}

#A text widget that can be placed on a UI, without a message
TT_CTW_Prefix<localizes>:message = "Text added to the start of this widget's text."
TT_CTW_Suffix<localizes>:message = "Text added to the end of this widget's text."
CanvasTextWidget := class<concrete>(BaseTextWidget) : 
    @editable{ToolTip := TT_Position} Position : CanvasPosition = CanvasPosition{}
    @editable{ToolTip := TT_CTW_Prefix} Prefix : string = ""
    @editable{ToolTip := TT_CTW_Suffix} Suffix : string = ""
    
#A text widget that can be placed on a UI, with a message
TT_CTMW_TextMessage<localizes>:message = "What this text widget should display."
CanvasTextMessageWidget := class<concrete>(CanvasTextWidget) : 
    @editable{ToolTip := TT_CTMW_TextMessage} TextMessage : string = ""

    #Creates and returns a text widget
    GetNewWidget<override>() : text_block =
        var TW : text_block = text_block{
            DefaultText := MasterS2M(TextMessage)
            DefaultTextColor := TextColor
            DefaultTextOpacity := TextOpacity
            DefaultTextSize := TextSize * 1.0  # <-- ADD THIS LINE
            DefaultShadowColor := TextShadowColor
            DefaultShadowOffset := option{TextShadowOffset}
            DefaultShadowOpacity := TextShadowOpacity
            DefaultJustification := TextJustification
        }
        return TW

#A color widget that can be placed on a UI
CanvasColorWidget := class<concrete>(BaseColorWidget) : 
    @editable{ToolTip := TT_Position} Position : CanvasPosition = CanvasPosition{}

#A texture widget that can be placed on a UI
CanvasImageWidget := class<concrete>(BaseImageWidget) : 
    @editable{ToolTip := TT_Position} Position : CanvasPosition = CanvasPosition{}
    
#A base class for an editable button widget
TT_BBW_ButtonType<localizes>:message = "What type of button this widget will be."
TT_BBW_ButtonText<localizes>:message = "What this button widget should display."
BaseButtonWidget := class<concrete>():
    @editable{ToolTip := TT_BBW_ButtonType} ButtonType : UIButtonType = UIButtonType.Loud
    @editable{ToolTip := TT_BBW_ButtonText} ButtonText : string = ""

    #Creates and returns a new button widget
    GetNewWidget() : text_button_base =
        var AllButtons : UIAllButtons = UIAllButtons{}
        NewButton := AllButtons.GetButton(ButtonType)
        NewButton.SetText(MasterS2M(ButtonText))
        return NewButton

#Class that contains multiple buttons that is used to change which button appears
UIAllButtons := class<concrete>():
    var LoudButton : button_loud = button_loud{}
    var QuietButton : button_quiet = button_quiet{}
    var RegularButton : button_regular = button_regular{}

    GetButton(Type : UIButtonType) : text_button_base=
        if(Type = UIButtonType.Loud):
            return LoudButton

        else if(Type = UIButtonType.Regular):
            return RegularButton

        else if(Type = UIButtonType.Quiet):
            return QuietButton

        return LoudButton

#List of different button types
UIButtonType := enum:
    Loud
    Regular
    Quiet

#A base class for an editable text widget
BaseTextWidget:= class<concrete>():
    @editable TextColor : color = White
    @editable TextJustification : text_justification = text_justification.Left
    @editable TextOpacity : type{_X : float where _X >= 0.0, _X <= 1.0} = 1.0
    @editable TextSize : int = 16
    @editable TextShadowColor : color = color{}
    @editable TextShadowOffset : vector2 = vector2{X:= 1.0 , Y:= 1.0}
    @editable TextShadowOpacity : type{_X : float where _X >= 0.0, _X <= 1.0} = 1.0

    #Creates and returns a new text widget
    GetNewWidget() : text_block =
        var TW : text_block = text_block{
            DefaultTextColor := TextColor
            DefaultTextOpacity := TextOpacity
            DefaultTextSize := TextSize * 1.0  # <-- ADD THIS LINE HERE TOO
            DefaultShadowColor := TextShadowColor
            DefaultShadowOffset := option{TextShadowOffset}
            DefaultShadowOpacity := TextShadowOpacity
            DefaultJustification := TextJustification
        }
        return TW

#A base class for an editable color widget
BaseColorWidget:= class<concrete>():
    @editable DefaultColor : color = color{}
    @editable DefaultOpacity : type{_X : float where _X >= 0.0, _X <= 1.0} = 1.0

    #Creates and returns a new color widget
    GetNewWidget() : color_block =
        var CW : color_block = color_block{
            DefaultColor := DefaultColor
            DefaultOpacity := DefaultOpacity
        }
        return CW

#A base class for an editable texture widget
BaseImageWidget := class<concrete>():
    @editable var Image : ?texture = false
    @editable ImageTint : color = White

    #Creates and returns a new image widget
    GetNewWidget() : texture_block =
        var IW : texture_block = texture_block{DefaultImage := MasterAssets.Placeholder , DefaultTint := ImageTint}
        if(NewImage := Image?){IW.SetImage(NewImage)}
        return IW

#Moves a widget from one position to another
MoveWidgetPosition(MovedWidget : widget , RootWidget : canvas, CurrentPosition : CanvasPosition , NewOffsets : margin , Time : float)<suspends> : CanvasPosition=
    NewCanvasPosition := CanvasPosition{
        AnchorX := CurrentPosition.AnchorX
        AnchorY := CurrentPosition.AnchorY
        Left := NewOffsets.Left
        Top := NewOffsets.Top
        Right := NewOffsets.Right
        Bottom := NewOffsets.Bottom
        Allignment := CurrentPosition.Allignment
        ZOrder := CurrentPosition.ZOrder
    }
    var ScaleXStackbox : stack_box = stack_box{Orientation := orientation.Horizontal}
    var ScaleYStackbox : stack_box = stack_box{Orientation := orientation.Horizontal}
    var PositionXStackbox : stack_box = stack_box{Orientation := orientation.Horizontal}
    var PositionYStackbox : stack_box = stack_box{Orientation := orientation.Vertical}
    var NotXScaleMover : color_block = color_block{DefaultOpacity := 0.0 , DefaultDesiredSize := vector2{X:= 0.0, Y:= 0.0}}
    var YScaleMover : color_block = color_block{DefaultOpacity := 0.0}
    var XPositionMover : color_block = color_block{DefaultOpacity := 0.0}
    var YPositionMoverPlusXScaleMover : color_block = color_block{DefaultOpacity := 0.0}
    if(ToTextureBlock := texture_block[MovedWidget]):
        ToTextureBlock.SetDesiredSize(vector2{X:= 0.0, Y:= 0.0})
    else if(ToColorBlock := color_block[MovedWidget]):
        ToColorBlock.SetDesiredSize(vector2{X:= 0.0, Y:= 0.0})
    XScaleDifference : float = Abs(NewOffsets.Right) - Abs(CurrentPosition.Right)
    YScaleDifference : float = Abs(NewOffsets.Bottom) - Abs(CurrentPosition.Bottom)
    var XScaleValue : float = Abs(CurrentPosition.Right)
    var YScaleValue : float = Abs(CurrentPosition.Bottom)
    XScaleMovementAmount := ((XScaleDifference/Time)/30.0)
    YScaleMovementAmount := ((YScaleDifference/Time)/30.0)
    XMovementDifference := (NewOffsets.Left - CurrentPosition.Left) * -1.0
    YMovementDifference := (NewOffsets.Top - CurrentPosition.Top) * -1.0
    var XPosValue : float = XScaleDifference * CurrentPosition.Allignment.X
    var YPosValue : float = YScaleDifference * CurrentPosition.Allignment.Y 
    if(XMovementDifference >= 0.0):
        set XPosValue += XMovementDifference
    if(YMovementDifference >= 0.0):
        set YPosValue += YMovementDifference
    XCorrectionMovementAmount := (((XPosValue)/Time) / 30.0)
    YCorrectionMovementAmount := (((YPosValue)/Time) / 30.0)
    XMovementAmount := (((XMovementDifference)/Time) / 30.0)
    YMovementAmount := (((YMovementDifference)/Time) / 30.0)
    YPositionMoverPlusXScaleMover.SetDesiredSize(vector2{X:=XScaleValue, Y:= YPosValue})
    YScaleMover.SetDesiredSize(vector2{X:=0.0, Y:= YScaleValue})
    XPositionMover.SetDesiredSize(vector2{X:=XPosValue, Y:= 0.0})

    ScaleXStackbox.AddWidget(stack_box_slot{Widget := MovedWidget , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill , Distribution := option{1.0}})
    ScaleXStackbox.AddWidget(stack_box_slot{Widget := NotXScaleMover , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill})

    ScaleYStackbox.AddWidget(stack_box_slot{Widget := YScaleMover , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill})
    ScaleYStackbox.AddWidget(stack_box_slot{Widget := ScaleXStackbox , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill , Distribution := option{1.0}})


    PositionYStackbox.AddWidget(stack_box_slot{Widget := YPositionMoverPlusXScaleMover , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill})
    PositionYStackbox.AddWidget(stack_box_slot{Widget := ScaleYStackbox , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill})

    PositionXStackbox.AddWidget(stack_box_slot{Widget := XPositionMover , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill})
    PositionXStackbox.AddWidget(stack_box_slot{Widget := PositionYStackbox , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill})


    var AddLeft : float = CurrentPosition.Left
    var AddTop : float = CurrentPosition.Top
    
    if(XMovementDifference >= 0.0):
        set AddLeft = NewOffsets.Left
    if(YMovementDifference >= 0.0):
        set AddTop = NewOffsets.Top

    if(XPosValue < 0.0):
        set AddLeft += XPosValue
        set XPosValue = 0.0
        
    if(YPosValue < 0.0):
        set AddTop += YPosValue
        set YPosValue = 0.0

    RootWidget.AddWidget(CurrentPosition.MakeCanvasSlot(PositionXStackbox , option{CanvasPosition{MaybeRight := option{NewOffsets.Right} , MaybeBottom := option{NewOffsets.Bottom} , MaybeTop := option{AddTop} , MaybeLeft := option{AddLeft}}}))

    race:
        block:
            Sleep(Time)
            YScaleMover.SetVisibility(widget_visibility.Hidden)
            XPositionMover.SetVisibility(widget_visibility.Hidden)
            YPositionMoverPlusXScaleMover.SetVisibility(widget_visibility.Hidden)
            NotXScaleMover.SetVisibility(widget_visibility.Hidden)
            return NewCanvasPosition
        loop:
            Sleep(0.0)
            set XScaleValue += XScaleMovementAmount
            set YScaleValue += YScaleMovementAmount
            
            set XPosValue -= (XCorrectionMovementAmount + XMovementAmount)
            set YPosValue -= (YCorrectionMovementAmount + YMovementAmount) 

    
            YScaleMover.SetDesiredSize(vector2{X:=0.0, Y:= YScaleValue})

            XPositionMover.SetDesiredSize(vector2{X:=XPosValue, Y:= 0.0})

            YPositionMoverPlusXScaleMover.SetDesiredSize(vector2{X:=XScaleValue, Y:= YPosValue})
    return NewCanvasPosition
    


#Localize Classes =============================================================================================================================================================

#Converts a values to agents to a message
MasterS2M<localizes>(String : string) : message = "{String}"
MasterA2M<localizes>(Agent : agent) : message = "{Agent}"
MessageCombine4<localizes>(Message1 : message, Message2 : message,Message3 : message , Message4 : message) : message = "{Message1}{Message2}{Message3}{Message4}"
Suffixes: []string = array{"", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd", "Td" , "Qt" , "Qd" , "Sd", "St" , "O" , "N", "Vg" , "Uvg" , "Dvg", "Tvg"}

#Used to round amounts, cut off decimal placs, and add Prefix/Suffixs
RoundedString(Prefix : string , Input:float, Decimals:int , Suffix : string) : string = 
    var NumEnder : string = ""
    var MainSuffix : string = ""
    var NewInput : float = Input

    # Determine magnitude and index for suffix
    if:
        Magnitude := Int[Log(10.0 , Input)] * 1.0
        SuffixIndex : int = Int[Magnitude / 3.0]

        NewSuffix := Suffixes[SuffixIndex]
        set NumEnder = NewSuffix
            
        Divisor: float = Pow(10.0, (SuffixIndex * 3.0)) 
        var RoundedValue : float = Input / Divisor

        if:
            RoundedValue >= 1000.0 and SuffixIndex < Suffixes.Length - 1
            set RoundedValue = RoundedValue / 1000.0
            NS := Suffixes[SuffixIndex + 1]
            set NumEnder = NS

        set NewInput = RoundedValue

    set MainSuffix = Suffix

    var String : []char = ToString(NewInput)
    
    if (DotIndex := String.Find['.']):
        if(Decimals > 0):
            # Include decimals
            StopIndex := Min(DotIndex + Decimals + 1, String.Length)
            if(FinalString := String.Slice[0, StopIndex]):
                # Build string manually without ToString
                var Result : string = ""
                for(C : FinalString):
                    set Result = "{Result}{C}"
                return ("{Prefix}{Result}{NumEnder}{MainSuffix}")
        else:
            # No decimals - build string manually
            if(IntegerPart := String.Slice[0, DotIndex]):
                var Result : string = ""
                for(C : IntegerPart):
                    set Result = "{Result}{C}"
                return ("{Prefix}{Result}{NumEnder}{MainSuffix}")
    else:
        # No decimal point
        var Result : string = ""
        for(C : String):
            set Result = "{Result}{C}"
        return ("{Prefix}{Result}{NumEnder}{MainSuffix}")
    
    return ("N/A")
        

#Returns the rounded and truncated float, as a message
RoundedAmount(Prefix : string , Input:float, Decimals:int , Suffix : string) : message =
    MasterS2M(RoundedString(Prefix , Input , Decimals , Suffix))

#returns a number from a char
ReturnNum(Letter : char)<transacts>:float=
    case(Letter):
        '0' => 0.0
        '1' => 1.0
        '2' => 2.0
        '3' => 3.0
        '4' => 4.0
        '5' => 5.0
        '6' => 6.0
        '7' => 7.0
        '8' => 8.0
        '9' => 9.0
        _ => 0.0

#checks if a char is a number
IsNumber(Char : char)<transacts>: logic=
    case(Char):
        '0' => true
        '1' => true
        '2' => true
        '3' => true
        '4' => true
        '5' => true
        '6' => true
        '7' => true
        '8' => true
        '9' => true
        _ => false


# Converts a float into a string with abbreviation
FloatToStringValue(Value : float, ?Decimals : int = 1)<transacts>:string=
    var Output : string = ""
    var NewValue : float = Value
    var Suffix : string = ""

    if(Value >= 1.0):
        if:
            Magnitude := Int[Log(10.0, Value)] * 1.0
            SuffixIndex : int = Int[Magnitude / 3.0]

            if(SuffixIndex < Suffixes.Length):
                Divisor : float = Pow(10.0, (SuffixIndex * 3.0))
                NewValue = Value / Divisor
                Suffix = Suffixes[SuffixIndex]
            else:
                NewValue = Value
                Suffix = ""

    var StringValue : []char = ToString(NewValue)
    var FinalString : string = ""
    var Zeros : string = "00000000"

    if (DotIndex := StringValue.Find['.']):
        StopIndex := if (Decimals > 0) { Min(DotIndex+Decimals+1,StringValue.Length) } else { DotIndex }
        if(AfterDecimal := StringValue.Slice[DotIndex+1,DotIndex+Decimals+1], NewZeros := Zeros.Slice[0,Decimals]):
            if(AfterDecimal = NewZeros):
                if(Trimmed := StringValue.Slice[0, DotIndex]):
                    set FinalString = Trimmed
            else:
                if(Trimmed := StringValue.Slice[0, StopIndex]):
                    set FinalString = Trimmed
    else:
        set FinalString = StringValue.ToString()

    return "{FinalString}_{Suffix}"
        

#parses a string to a float
GetAmountFromString(InString : string)<transacts>:float=
    var NumberPartString : string = InString
    var SuffixPartString : string = ""
    var FinalNum : float = 0.0

    if (UnderIndex := InString.Find['_']):
        if:
            NumPart := InString.Slice[0, UnderIndex]
            SuffixPart := InString.Slice[UnderIndex + 1, InString.Length]
        then:
            set NumberPartString = NumPart
            set SuffixPartString = SuffixPart

    var BaseValue : float = 0.0
    var DecimalValue : float = 0.0
    var DecimalMultiplier : float = 0.1
    var IsParsingDecimal : logic = false

    for(Char : NumberPartString):
        if(Char = '.'):
            set IsParsingDecimal = true
        else if (IsNumber(Char)?):
            NumVal := ReturnNum(Char)
            if(not IsParsingDecimal?):
                set BaseValue = (BaseValue * 10.0) + NumVal
            else:
                set DecimalValue += NumVal * DecimalMultiplier
                set DecimalMultiplier *= 0.1

    set FinalNum = BaseValue + DecimalValue

    if(SuffixPartString <> ""):
        var SuffixFound : logic = false
        for(idx -> Suff : Suffixes, not SuffixFound?):
            if(SuffixPartString = Suff):
                Multiplier := Pow(10.0, (idx * 3.0))
                set FinalNum *= Multiplier
                set SuffixFound = true

    return FinalNum

#parses a string to a float
ParseStringValue(InString : string)<transacts>:float=
    var CurrentValue : string = InString
    HasAbb := if(InString.Contains['_']){1}else{0}
    HasFloat := if(InString.Contains['.']){1}else{0}
    if(not HasFloat = 1):
        if:
            HasAbb = 1
            SplitResult := InString.Split['_']
        then:
            set CurrentValue = "{SplitResult(0).ToString()}.0_{SplitResult(1)}"

        else:
            set CurrentValue = "{InString}.0_"
        
    else:
        if:
            HasAbb = 0
        then:
            set CurrentValue = "{InString}_"

    return GetAmountFromString(CurrentValue)
    

#splits a char array into two arrays based on a seperator
(CharArray : []char).Split<public>(Seperator : char)<transacts><decides>:tuple([]char, []char) =
    CharArray.Length > 1
    var SplitIndex : int = 0
    var Found : logic = false
    for(Index -> Value : CharArray, not Found?):
        if(Value = Seperator):
            set Found = true
            set SplitIndex = Index
            
    if(Found?):
        PreSeperatorList := CharArray.Slice[0, SplitIndex]
        PostSeperatorList := CharArray.Slice[SplitIndex + 1, CharArray.Length]
        return (PreSeperatorList, PostSeperatorList)
    else:
        return (CharArray, array{})

#checks if a char array contains a value
(CharArray : []char).Contains(Value : char)<computes><decides>:void=
    CharArray.Find[Value]

#checks if a char array contains a list of values
(CharArray : []char).Contains(Values : []char)<computes><decides>:void=
    for(Value : Values):
        CharArray.Find[Value]

#converts a char array to a string
(CharArray : []char).ToString()<transacts>:string=
    var FinalString : string = ""
    for(Value : CharArray):
        set FinalString = "{FinalString}{Value}"
    return FinalString

#Animation Controller =============================================================================================================================================================

#Custom keyframe animation class
TT_CKF_DeltaLocation<localizes>:message = "Delta/Change in position for this keyframe - This will be added to the current position of the object"
TT_CKF_DeltaRotation<localizes>:message = "Delta/Change in rotation for this keyframe - This will be added to the current rotation of the object"
TT_CKF_DeltaScale<localizes>:message = "Delta/Change in scale for this keyframe - This will be multiplied by the current scale of the object"
TT_CKF_Time<localizes>:message = "The time it will take to complete this keyframe"
TT_CKF_InterpolationType<localizes>:message = "The interpolation/easing type to use for this keyframe"
Custom_Keyframe_Animation := class<concrete>:
    @editable{ToolTip := TT_CKF_DeltaLocation} DeltaLocation : vector3 = vector3{}
    @editable{ToolTip := TT_CKF_DeltaRotation} DeltaRotation : rotation = rotation{}
    @editable{ToolTip := TT_CKF_DeltaScale} DeltaScale : vector3 = vector3{X := 1.0, Y := 1.0, Z := 1.0}
    @editable{ToolTip := TT_CKF_Time} Time : float = 1.0
    @editable{ToolTip := TT_CKF_InterpolationType} InterpolationType : CustomInterpTypes = CustomInterpTypes.InterpLinear

#Gets keyframe deltas and total duration from a list of custom keyframes
GetKeyframeDeltas(InKeyframes : []Custom_Keyframe_Animation):tuple([]keyframe_delta, float)=
    var Duration : float = 0.0
    Res : []keyframe_delta = 
        for(Keyframe : InKeyframes):
            set Duration += Keyframe.Time
            NewKeyframe := keyframe_delta:
                DeltaLocation := Keyframe.DeltaLocation
                DeltaRotation := Keyframe.DeltaRotation
                DeltaScale := Keyframe.DeltaScale
                Time := Keyframe.Time
                Interpolation := GetInterpType(Keyframe.InterpolationType)
    return (Res, Duration)

#Different interpolation types used for keyframes
CustomInterpTypes := enum:
    InterpLinear
    InterpEase
    InterpEaseIn
    InterpEaseOut
    InterpEaseInOut

#Returns a built in interpolation type based off of the selected type from the custom enum
GetInterpType(CustomInterpType : CustomInterpTypes) : cubic_bezier_parameters=
    if(CustomInterpType = CustomInterpTypes.InterpLinear){return Linear}
    if(CustomInterpType = CustomInterpTypes.InterpEase){return Ease}
    if(CustomInterpType = CustomInterpTypes.InterpEaseIn){return EaseIn}
    if(CustomInterpType = CustomInterpTypes.InterpEaseOut){return EaseOut}
    if(CustomInterpType = CustomInterpTypes.InterpEaseInOut){return EaseInOut}
    return Linear

#Function that moves a prop by a location using animation controller
(InProp:creative_prop).ACMoveToLocation(Location : vector3 , Rotation: rotation, Scale : vector3, Time : float , CustomInterpType : CustomInterpTypes)<suspends> : void =
    InterpType := GetInterpType(CustomInterpType)
    MovementKeyFrame : keyframe_delta = keyframe_delta
    {
        DeltaLocation := (Location)
        DeltaRotation := Rotation
        DeltaScale := (Scale)
        Time := Time
        Interpolation := InterpType
    } 
    if (AController := InProp.GetAnimationController[]):
        KeyFrames:[]keyframe_delta = array { MovementKeyFrame }
        AController.SetAnimation(KeyFrames, ?Mode:=animation_mode.OneShot)
        AController.Play()
    Sleep(Time)

#Function that moves a prop to a location using animation controller
(InProp:creative_prop).ACMoveTo(Location : vector3 , Rotation: rotation, Scale : vector3, Time : float , CustomInterpType : CustomInterpTypes)<suspends> : void =
    InterpType := GetInterpType(CustomInterpType)
    CurrentTransform := InProp.GetTransform()
    MovementKeyFrame : keyframe_delta = keyframe_delta
    {
        DeltaLocation := (Location - CurrentTransform.Translation)
        DeltaRotation := MakeComponentWiseDeltaRotation(CurrentTransform.Rotation, Rotation)
        DeltaScale := Scale / CurrentTransform.Scale
        Time := Time
        Interpolation := InterpType
    } 
    if (AController := InProp.GetAnimationController[]):
        KeyFrames:[]keyframe_delta = array { MovementKeyFrame }
        AController.SetAnimation(KeyFrames, ?Mode:=animation_mode.OneShot)
        AController.Play()
    Sleep(Time)

#Utility =============================================================================================================================================================

#custom cancelable task
custom_cancelable<public> := class:
    var Canceled : logic = false

    CancelEvent : event() = event(){}

    Cancel():void=
        set Canceled = true
        CancelEvent.Signal()

#custom subscribable class
custom_subscribable<public>(t:type)<computes> := class<public>(awaitable(t)):
    UpdateEvent : event(t) = event(t){}
    Await<override>()<suspends>:t=
        return UpdateEvent.Await()

    Subscribe(Callback:type {__(:t):void}):custom_cancelable=
        Cancelable := custom_cancelable{}
        spawn{_WaitForEvent(Callback, Cancelable)}

        Cancelable

    _WaitForEvent(Callback:type {__(:t):void}, Cancelable: custom_cancelable)<suspends>:void=
        race:
            block:
                Cancelable.CancelEvent.Await()
            # Wait for payload to be sent
            loop:
                Payload := UpdateEvent.Await()

                # Just in case
                if(not Cancelable.Canceled?):
                    Callback(Payload)
                else:
                    break # Just in case

#LOGGER =================================================================================================================================================================================


<#Log Example
-------------------------------------------------------------------------------------------------
log_resource_manager := class(log_channel){}

Devive_manaager := class(creative_device):
    Logger : log = log{Channel:=log_resource_manager}
    @editable{ToolTip := TT_LogSettings} LogSettings : ?LogSetting = false

    Func():void=
        Logger.AddLog("This is Debug" , log_level.Debug , LogSettings)
        Logger.AddLog("This is Verbose" , log_level.Verbose , LogSettings)
        Logger.AddLog("This is Normal" , log_level.Normal , LogSettings)
        Logger.AddLog("This is Warning" , log_level.Warning , LogSettings)
        Logger.AddLog("This is Error" , log_level.Error , LogSettings)
----------------------------------------------------------------------------------------------------
#>

#Base Log manager
log_base := class(log_channel){}

#Combines Log Channel Class
CustomLogChannel := class():
    var LogChannel : log_base = log_base{}
    var LogSettings : ?LogSetting = false
    var Logger : log = log{Channel:=log_base}

#Logger Tool Tip
TT_LogSettings<localizes>:message = "Settings used to control which logs will appear for this device."

#Settings used to control which logs will appear for each device
TT_ShowDebug<localizes>:message = "#Settings used to control which logs will appear for this device."
TT_ShowVerbose<localizes>:message = "#Settings used to control which logs will appear for this device."
TT_ShowNormal<localizes>:message = "#Settings used to control which logs will appear for this device."
TT_ShowWarning<localizes>:message = "#Settings used to control which logs will appear for this device."
TT_ShowError<localizes>:message = "#Settings used to control which logs will appear for this device."
LogSetting := class<concrete>():
    @editable{ToolTip := TT_ShowDebug} ShowDebug : logic = false
    @editable{ToolTip := TT_ShowVerbose} ShowVerbose : logic = false
    @editable{ToolTip := TT_ShowNormal} ShowNormal : logic = false
    @editable{ToolTip := TT_ShowWarning} ShowWarning : logic = false
    @editable{ToolTip := TT_ShowError} ShowError : logic = false

#Adds the log, controlling which is shown
(InLogger : log).AddLog(Text : string , Level : log_level , LogSettings : ?LogSetting)<transacts>:void=
    if(LS := LogSettings?):
        case(Level):
            log_level.Debug => if(LS.ShowDebug?){InLogger.Print(Text, ?Level := Level)}
            log_level.Verbose => if(LS.ShowVerbose?){InLogger.Print(Text, ?Level := Level)}
            log_level.Normal => if(LS.ShowNormal?){InLogger.Print(Text, ?Level := Level)}
            log_level.Warning => if(LS.ShowWarning?){InLogger.Print(Text, ?Level := Level)}
            log_level.Error => if(LS.ShowError?){InLogger.Print(Text, ?Level := Level)}
        
# Pop Up Helper Functions =============================================================================================================================================================

#Class to create a new PopUp
PopUpCreator := class():
    var PopUpAnimationSettings : PopUpAnimationSetting = PopUpAnimationSetting{}
    ResetTimerEvent<public> : event(tuple(agent,float)) = event(tuple(agent,float)){}
    var PopUpCanvas : canvas = canvas{}
    var TotalUIs : []TotalUI = array{}
    var EntireAnimatedUIs : []AnimatedUI = array{}
    AnimatedAddedEvent : event() = event(){}
    var AnimatedUIQueue : []AnimatedUI = array{}
    BumpEvent : event() = event(){}
    var RunningZOrder : int = 0
    
    # NEW: For tracking pool usage
    var ResourceManagerRef : ?Resource_Manager = false
    var PlayerRef : ?player = false
    
    #Initializes the pop up by adding the canvas to the players UI
    InitializePopUp(Agent : agent) : void=
        if(Player := player[Agent],PlayerUI := GetPlayerUI[Player]):
            PlayerUI.AddWidget(PopUpCanvas)
            set PlayerRef = option{Player}
    
    #Queues pop ups for 0.5 seconds to know whether or not a bump is needed
    HandleTempQueue(NewAnimationUI : AnimatedUI)<suspends> : void=
        set AnimatedUIQueue += array{NewAnimationUI}
        Sleep(0.5)
        if(NewElement := AnimatedUIQueue.Find[NewAnimationUI] , NewArray := AnimatedUIQueue.RemoveElement[NewElement]){set AnimatedUIQueue = NewArray}
    
    # NEW: Get next HUD from pool
    GetPopupHUD() : ?hud_message_device =
        if(RM := ResourceManagerRef?, P := PlayerRef?):
            Len : int = PopUpAnimationSettings.PopupHUDPool.Length
            if (Len > 0):
                var idx : int = 0
                if (Prev := RM.NextPopupIdx[P]):
                    set idx = Prev
                
                if (idx >= Len):
                    set idx = 0
                
                if (Dev := PopUpAnimationSettings.PopupHUDPool[idx]):
                    var next : int = idx + 1
                    if (next >= Len):
                        set next = 0
                    if (set RM.NextPopupIdx[P] = next) {}
                    return option{Dev}
        return false
    
                # NEW: Show HUD popup
    ShowHUDPopup(ShowPopUpData : PopUpData, Amount : float) : void =
        if (Amount = 0.0):
            return
        
        if(P := PlayerRef?):
            # Call GetPopupHUD OUTSIDE the nested if to avoid no_rollback context
            MaybeHUD := GetPopupHUD()
            if(HUD := MaybeHUD?):
                Sign : string = if (Amount >= 0.0) { "+" } else { "-" }
                AbsF : float = if (Amount < 0.0) { -Amount } else { Amount }
                
                # Format the message with resource name and amount
                FormattedAmount := RoundedString("", AbsF, 0, "")
                Msg := MasterS2M("{Sign}{FormattedAmount}")
                
                HUD.SetText(Msg)
                HUD.SetDisplayTime(PopUpAnimationSettings.PopupDisplayTime)
                HUD.Show(P)

    #Handles adding both total and animated uis
    AddPopUp(Player : player , ShowPopUpData : PopUpData , Amount : float)<suspends> : void=  
        # NEW: Show HUD popup immediately (no spawn needed)
        ShowHUDPopup(ShowPopUpData, Amount)
        
        # Canvas-based animated popup
        if(AS := PopUpAnimationSettings.AnimationSettings?):
            NewAnimationUI := AnimatedUI{
                AnimatedPopUpData := ShowPopUpData
                PopUp := Self
                AnimatedSettings := AS
                Amount := Amount
            }
            if(IsInQueue := AnimatedUIQueue[0]):
                if(NewArray := AnimatedUIQueue.RemoveElement[0]){set AnimatedUIQueue = NewArray}
                BumpEvent.Signal()
                spawn{NewAnimationUI.Add()}
            else:
                spawn{NewAnimationUI.Add()}
        
        #Handles Total Pop Up (canvas-based)
        if(TS := PopUpAnimationSettings.TotalSettings?):
            var FoundTotal : ?TotalUI = false
            for(Total : TotalUIs , not FoundTotal?):
                if(Total.TotalPopUpData.PopUpName = ShowPopUpData.PopUpName):
                    set FoundTotal = option{Total}
            ZOffset : float = TS.ZOffset * TotalUIs.Length
            if(IsFound := FoundTotal?):
                IsFound.Reset(Amount)
            else:  
                NewTotal := TotalUI{
                    TotalPopUpData := PopUpData:
                        PopUpName := ShowPopUpData.PopUpName
                        PopUpValue := ShowPopUpData.PopUpValue
                        PopUpImage := ShowPopUpData.PopUpImage
                        SuffixData := false
                    PopUp := Self
                    TotalSettings := TS
                }
                spawn{NewTotal.Add(Amount , ZOffset)}
                set TotalUIs += array{NewTotal}

#Class for the animated UI that appears on a pop up
AnimatedUI := class<unique>():
    AnimatedPopUpData : PopUpData
    PopUp : PopUpCreator
    AnimatedSettings : AnimationSetting
    Amount : float

    var AnimatedCanvas : canvas = canvas{}
    var AnimatedBackground : color_block = color_block{DefaultColor := Black,DefaultOpacity := 0.2}
    var AnimatedSuffixText : text_block = text_block{DefaultTextColor := Yellow,DefaultTextOpacity := 1.0,DefaultShadowOffset := option{vector2{X:=1.0,Y:=1.0}},DefaultShadowColor := Black}
    var AnimatedImage : texture_block = texture_block{DefaultImage := MasterAssets.Placeholder}

    var YPosValue : float = 0.0
    var Opacity : float = 1.0
    var CurrentTick : float = 0.0

    #Adds the pop up ui to the screen and tracks it
    Add()<suspends> : void=
        set PopUp.EntireAnimatedUIs += array{Self}

        AnimatedText := AnimatedSettings.PopUpCombinedSettings.AnimatedText.GetNewWidget()


        
        var NewLeft : float = AnimatedSettings.PopUpPosition.Left
        var NewTop : float = AnimatedSettings.PopUpPosition.Top
        var NewZOrder : type{_X:int where 0 <= _X, _X <= 2147483647} = 0
        set PopUp.RunningZOrder += 1
        if(UpdateZOrder := type{_X:int where 0 <= _X, _X <= 2147483647}[PopUp.RunningZOrder]){set NewZOrder = UpdateZOrder}
        if(DisplayRandom := AnimatedSettings.DisplayRandomSettings?):
            set NewLeft = GetRandomFloat(AnimatedSettings.PopUpPosition.Left - DisplayRandom.X, AnimatedSettings.PopUpPosition.Left + DisplayRandom.X)
            set NewTop = GetRandomFloat(AnimatedSettings.PopUpPosition.Top - DisplayRandom.Y, AnimatedSettings.PopUpPosition.Top + DisplayRandom.Y)
        race:
            #Waits to see if the UI should be bumped whilst other UIs are added in quick succession
            block:
                loop:
                    Sleep(0.0)
                    PopUp.BumpEvent.Await()
                    if(not AnimatedSettings.DisplayRandomSettings?):
                        set YPosValue -= (AnimatedSettings.VerticalDistance * 0.1)
                        set Opacity -= 0.1
                        set CurrentTick -= ((AnimatedSettings.Duration * 30.0) * 0.1)
            
            #Initializes the pop up, then delays for 0.5 seconds before animating 
            block:
                PopUp.AnimatedAddedEvent.Signal()

                AnimatedText.SetText(RoundedAmount(AnimatedSettings.PopUpCombinedSettings.AnimatedText.Prefix , Amount , PopUp.PopUpAnimationSettings.DecimalPlaces , AnimatedSettings.PopUpCombinedSettings.AnimatedText.Suffix))
                AnimatedSuffixText.SetText(MasterS2M(if(Suffix := AnimatedPopUpData.SuffixData?){RoundedString("(",Suffix.SuffixValue,1,")")}else{""}))

                AnimatedSuffixTextColor :=
                    if(Suffix := AnimatedPopUpData.SuffixData?):
                        AnimatedSettings.GetCriticalColor(Suffix.SuffixValue)
                    else:
                        TextSetting{}

                AnimatedSuffixText.SetTextColor(AnimatedSuffixTextColor.TextColor)
                AnimatedSuffixText.SetShadowColor(AnimatedSuffixTextColor.TextShadowColor)
                AnimatedSuffixText.SetShadowOffset(option{AnimatedSuffixTextColor.TextShadowOffset})

                AnimatedImage.SetImage(if(Suffix := AnimatedPopUpData.SuffixData?){Suffix.SuffixImage}else{AnimatedPopUpData.PopUpImage})

                AnimatedCanvas.AddWidget(AnimatedSettings.PopUpCombinedSettings.AnimatedText.Position.MakeCanvasSlot(AnimatedText , false))
                AnimatedCanvas.AddWidget(AnimatedSettings.PopUpCombinedSettings.AnimatedBackground.Position.MakeCanvasSlot(AnimatedSettings.PopUpCombinedSettings.AnimatedBackground.GetNewWidget() , false))
                SuffixSpacing := AnimatedText.GetText().Length * 10.0
                AnimatedCanvas.AddWidget(AnimatedSettings.PopUpCombinedSettings.AnimatedText.Position.MakeCanvasSlot(AnimatedSuffixText , option{CanvasPosition{MaybeLeft := option{SuffixSpacing}}}))
                AnimatedCanvas.AddWidget(AnimatedSettings.PopUpCombinedSettings.AnimatedImagePosition.MakeCanvasSlot(AnimatedImage , false))




                NewOffsets := AnimatedSettings.PopUpPosition.GetMargin(option{CustomMargin{MaybeTop := option{NewTop - AnimatedSettings.VerticalDistance} , MaybeLeft := option{NewLeft}}})
                CurrentPosition :=  AnimatedSettings.PopUpPosition.GetCanvas(option{CanvasPosition{MaybeLeft := option{NewLeft}, MaybeTop := option{NewTop} , MaybeZOrder := option{NewZOrder}}})

                var PositionYStackbox : stack_box = stack_box{Orientation := orientation.Vertical}
                var YPositionMoverPlusXScaleMover : color_block = color_block{DefaultOpacity := 0.0}
                YMovementDifference := (NewOffsets.Top - CurrentPosition.Top) * -1.0
                set YPosValue = YMovementDifference
                YMovementAmount := (((YMovementDifference)/AnimatedSettings.Duration) / 30.0)
                YPositionMoverPlusXScaleMover.SetDesiredSize(vector2{X:=0.0, Y:= YPosValue})
                PositionYStackbox.AddWidget(stack_box_slot{Widget := YPositionMoverPlusXScaleMover , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill})
                PositionYStackbox.AddWidget(stack_box_slot{Widget := AnimatedCanvas , HorizontalAlignment := horizontal_alignment.Fill , VerticalAlignment := vertical_alignment.Fill})
                PopUp.PopUpCanvas.AddWidget(CurrentPosition.MakeCanvasSlot(PositionYStackbox , option{CanvasPosition{MaybeRight := option{NewOffsets.Right} , MaybeBottom := option{NewOffsets.Bottom} , MaybeTop := option{NewOffsets.Top} , MaybeLeft := option{NewOffsets.Left}}}))
    
                var TicsWaiting : int = 0
                race:
                    block:
                        loop:
                            Sleep(0.0)
                            set TicsWaiting += 1
                            if(TicsWaiting >= 15):
                                break
                    block:
                        PopUp.AnimatedAddedEvent.Await()
                    
                spawn{PopUp.HandleTempQueue(Self)}
                MovePopUpPosition(TicsWaiting, AnimatedCanvas , AnimatedText , AnimatedSuffixText , PopUp.PopUpCanvas, AnimatedSettings.PopUpPosition.GetCanvas(option{CanvasPosition{MaybeLeft := option{NewLeft}, MaybeTop := option{NewTop} , MaybeZOrder := option{NewZOrder}}}) , AnimatedSettings.PopUpPosition.GetMargin(option{CustomMargin{MaybeTop := option{NewTop - AnimatedSettings.VerticalDistance} , MaybeLeft := option{NewLeft}}}) , AnimatedSettings.Duration , YPositionMoverPlusXScaleMover , PositionYStackbox)

                AnimatedCanvas.SetVisibility(widget_visibility.Hidden)
                PopUp.PopUpCanvas.RemoveWidget(AnimatedCanvas)

                if(NewElement := PopUp.EntireAnimatedUIs.Find[Self] , NewArray := PopUp.EntireAnimatedUIs.RemoveElement[NewElement]){set PopUp.EntireAnimatedUIs = NewArray}
                if(PopUp.EntireAnimatedUIs.Length <= 0):
                    set PopUp.RunningZOrder = 0
                return


    #Moves the pop up to the new final position
    MovePopUpPosition(TicsWaiting : int ,MovedWidget : widget , TB : text_block , SuffixTB : text_block , RootWidget : canvas, CurrentPosition : CanvasPosition , NewOffsets : margin , Time : float , YPositionMoverPlusXScaleMover : color_block , PositionYStackbox : stack_box)<suspends> : void=
        OpacityCorrectionAmount := ((1.0/Time) / 30.0)
        set CurrentTick = (Time * 30.0) - (TicsWaiting * 1.0)
        YMovementDifference := (NewOffsets.Top - CurrentPosition.Top) * -1.0
        set YPosValue = YMovementDifference
        YMovementAmount := (((YMovementDifference)/AnimatedSettings.Duration) / 30.0)
        race:
            block:
                loop:
                    Sleep(0.0)
                    set CurrentTick -= 1.0
                    if(CurrentTick <= 0.0):
                        YPositionMoverPlusXScaleMover.SetVisibility(widget_visibility.Hidden)
                        RootWidget.RemoveWidget(PositionYStackbox)
                        return
                
            loop:
                Sleep(0.0)
                set YPosValue -= (YMovementAmount)
                set Opacity -= OpacityCorrectionAmount
                if(NewOpacity:= type{_X : float where _X >= 0.0, _X <= 1.0}[Opacity]):
                    TB.SetTextOpacity(NewOpacity)
                    TB.SetShadowOpacity(NewOpacity)
                    SuffixTB.SetTextOpacity(NewOpacity)
                    SuffixTB.SetShadowOpacity(NewOpacity)
    
                YPositionMoverPlusXScaleMover.SetDesiredSize(vector2{X:=0.0, Y:= YPosValue})

#Class for the total ui that appears on a pop up
TotalUI := class<unique>():
    TotalPopUpData : PopUpData
    PopUp : PopUpCreator
    TotalSettings : TotalSetting
    var TotalCanvas : canvas = canvas{}
    var TotalImage : texture_block = texture_block{DefaultImage := MasterAssets.Placeholder}
    var TotalAmount : float = 0.0
    var ResetTime : float = 0.0
    ResetEvent : event() = event(){}

    var TotalText : text_block = text_block{}

    #Resets the current time and adds the new amount to the total
    Reset(Amount : float) : void=
        set TotalAmount += Amount
        TotalText.SetText(RoundedAmount(TotalSettings.TotalCombinedSettings.TotalText.Prefix , TotalAmount , PopUp.PopUpAnimationSettings.DecimalPlaces , TotalSettings.TotalCombinedSettings.TotalText.Suffix))
        set ResetTime = TotalSettings.DisplayDuration * 30.0

    #Adds the UI to the players ui
    Add(Amount : float , ZOffset : float)<suspends> : void=
        NewTotal := TotalSettings.TotalCombinedSettings.TotalText.GetNewWidget()
        set TotalText = NewTotal

        set TotalAmount += Amount
        set ResetTime = TotalSettings.DisplayDuration * 30.0
        TotalText.SetText(RoundedAmount(TotalSettings.TotalCombinedSettings.TotalText.Prefix , TotalAmount , PopUp.PopUpAnimationSettings.DecimalPlaces , TotalSettings.TotalCombinedSettings.TotalText.Suffix))
        TotalImage.SetImage(TotalPopUpData.PopUpImage)

        TotalCanvas.AddWidget(TotalSettings.TotalCombinedSettings.TotalBackground.Position.MakeCanvasSlot(TotalSettings.TotalCombinedSettings.TotalBackground.GetNewWidget() , false))
        TotalCanvas.AddWidget(TotalSettings.TotalCombinedSettings.TotalText.Position.MakeCanvasSlot(TotalText , false))
        TotalCanvas.AddWidget(TotalSettings.TotalCombinedSettings.TotalImagePosition.MakeCanvasSlot(TotalImage , false))
        PopUp.PopUpCanvas.AddWidget(TotalSettings.TotalPosition.MakeCanvasSlot(TotalCanvas,option{CanvasPosition{MaybeTop := option{TotalSettings.TotalPosition.Top + ZOffset}}}))
        spawn{UpdateLoop()}

    #Loop that waits for updates/resets
    UpdateLoop()<suspends> : void=
        loop:
            Sleep(0.0)
            set ResetTime -= 1.0
            if(ResetTime <=  0.0):
                TotalCanvas.SetVisibility(widget_visibility.Hidden)
                PopUp.PopUpCanvas.RemoveWidget(TotalCanvas)
                if(NewArray := PopUp.TotalUIs.RemoveFirstElement[Self]){set PopUp.TotalUIs = NewArray}
                break

#Class that controls different text settings
TextSetting:= class<concrete>():
    @editable TextShadowOffset : vector2 = vector2{}
    @editable TextColor : color = color{}
    @editable TextShadowColor : color = color{}

#Settings that control a pop up animation
TT_PAS_AnimationSettings<localizes>:message = "Controls how an animation displaying the collected resource will display."
TT_PAS_TotalSettings<localizes>:message = "Controls how an temporary ongoing count of collected resources will display."
PopUpAnimationSetting:= class<concrete>():
    @editable{ToolTip := TT_PAS_AnimationSettings} AnimationSettings : ?AnimationSetting = false
    @editable{ToolTip := TT_PAS_TotalSettings} TotalSettings : ?TotalSetting = false
    @editable DecimalPlaces : int = 0
    @editable PopupHUDPool : []hud_message_device = array{}
    @editable PopupDisplayTime : float = 0.9
    
#Settings that control the range the pop up can appear from its based location
CombinedAnimatedSetting:= class<concrete>():
    @editable AnimatedImagePosition : CanvasPosition = CanvasPosition{}
    @editable AnimatedBackground : CanvasColorWidget = CanvasColorWidget{}
    @editable AnimatedText : CanvasTextWidget = CanvasTextWidget{}

CombinedTotalSetting := class<concrete>():
    @editable TotalImagePosition : CanvasPosition = CanvasPosition{}
    @editable TotalBackground : CanvasColorWidget = CanvasColorWidget{}
    @editable TotalText : CanvasTextWidget = CanvasTextWidget{}

#Settings that control the range the pop up can appear from its based location
DisplayRandomSetting:= class<concrete>():
    @editable XRadius : float = 0.0
    @editable YRadius : float = 0.0

#The level of the pop up
PopUpLevel := class<concrete>:
    @editable FromValue : float = 1.0
    @editable CriticalTextColor : TextSetting = TextSetting{}

#Settings that control whether or not the total should be shown with the pop up
TT_PAS_PopUpCombinedSettings<localizes>:message = "The combined settings of this pop ups animation. These will be inside of their own separate canvas panel."
TT_PAS_PopUpPosition<localizes>:message = "The position of the pop up on the screen, this will be the position of the canvas panel of the PopUpCombinedSettings."
TT_PAS_CriticalColorLevels<localizes>:message = "Different crit levels that can be attributed to different colors."
TT_PAS_DisplayRandomSettings<localizes>:message = "If enabled, allows for the selection of an X and Y range that the pop up will randomly be spawned between. The ranges are added to the pop ups position."
TT_PAS_Duration<localizes>:message = "The duration this pop up will exist on the UI."
TT_PAS_VerticalDistance<localizes>:message = "The vertical distance the pop up will move during the duration of the pop up."
AnimationSetting:= class<concrete>():
    @editable{ToolTip := TT_PAS_PopUpCombinedSettings} PopUpCombinedSettings : CombinedAnimatedSetting = CombinedAnimatedSetting{}
    @editable{ToolTip := TT_PAS_PopUpPosition} PopUpPosition : CanvasPosition = CanvasPosition{}
    @editable{ToolTip := TT_PAS_CriticalColorLevels} CriticalColorLevels : ?[]PopUpLevel = false
    @editable{ToolTip := TT_PAS_DisplayRandomSettings} DisplayRandomSettings : ?vector2 = false
    @editable{ToolTip := TT_PAS_Duration} Duration : float = 0.0
    @editable{ToolTip := TT_PAS_VerticalDistance} VerticalDistance : float = 0.0

    GetCriticalColor(Value : float)<transacts>:TextSetting=
        if(CriticalLevels := CriticalColorLevels?):
            for(Level : CriticalLevels):
                if(Value >= Level.FromValue):
                    return Level.CriticalTextColor
        return TextSetting{}

#Settings that control whether or not the total should be shown with the pop up
TT_TAS_TotalCombinedSettings<localizes>:message = "The combined settings for controlling the pop ups total amount. These will be inside of their own separate canvas panel."
TT_TAS_TotalPosition<localizes>:message = "The position of the pop up's total on the screen, this will be the position of the canvas panel of the TotalCombinedSettings."
TT_TAS_DisplayDuration<localizes>:message = "The duration the total will display on the UI."
TT_TAS_ZOffset<localizes>:message = "The ZOffset that is added whenever more than one total is added to the screen at the same time."
TotalSetting:= class<concrete>():
    @editable{ToolTip := TT_TAS_TotalCombinedSettings} TotalCombinedSettings : CombinedTotalSetting = CombinedTotalSetting{}
    @editable{ToolTip := TT_TAS_TotalPosition} TotalPosition : CanvasPosition = CanvasPosition{}
    @editable{ToolTip := TT_TAS_DisplayDuration} DisplayDuration : float = 0.0
    @editable{ToolTip := TT_TAS_ZOffset} ZOffset : float = 0.0

#Determines the strength of the suffix text which is used to determine the color of the suffix text
SuffixTextStrength := enum:
    None
    Low
    Medium
    High
    VeryHigh

#Different suffix color options based on the strength of the crit
SuffixColor := class:
    NoneColor : color = color{}
    LowColor : color = color{}
    MediumColor : color = color{}
    HighColor : color = color{}
    VeryHighColor : color = color{}

#Data held for a suffix
PopUpSuffixData := class:
    SuffixValue : float
    SuffixStrength : SuffixTextStrength
    var SuffixStrengthColor : SuffixColor
    SuffixImage : texture

#Data held for a pop up
PopUpData := class:
    PopUpName : string
    PopUpValue : float
    SuffixData : ?PopUpSuffixData = false
    PopUpImage : texture


#Tycoon =============================================================================================================================================================

#Base custom class for players
Base_Player := class<unique>():
    Player : player

#Base class for creating a custom player
Base_Tycoon_Manager := class(creative_device):
    var PlayerList : [player]Base_Player = map{}

    #Calls the initialization function
    OnBegin<override>()<suspends>:void=
        TycoonOnBegin()

    #Initializes all players 
    TycoonOnBegin():void=
        for(Player : GetPlayspace().GetPlayers()){OnPlayerAdded(Player)}
        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)

    #Adds players to the player map
    OnPlayerAdded(InAgent : agent) : void=
        if:
            InPlayer := player[InAgent]
            not PlayerList[InPlayer]
            set PlayerList[InPlayer] = Base_Player{Player := InPlayer}

    #Removes players from the player map
    OnPlayerRemoved(InPlayer : player) : void=
        if:
            PlayerList[InPlayer]
            NewList := PlayerList.WithRemovedKey(InPlayer)?
            set PlayerList = NewList

#A class for tycoon devices that can be assigned in the npc helper
Helpable_Tycoon_Manager := class(Base_Tycoon_Manager):
    var CurrentIncomeTracker : tracker_device = tracker_device{}
    TaskCompletedEvent : event(int) = event(int){}
    var AutoRetarget : logic = false
    var IsOneShot : logic = true
    var HelperList : []agent = array{}

    AssignHelper(Agent : agent) : void=
        return

    RemoveHelper(Agent : agent, PAgent : agent) : void=
        return

    PerformTask(NAgent : agent, PAgent : agent, ShowPopUp : logic, ?TargetIndex : int = -1) : void=
        return

    GetFocusLocation(?TargetIndex : int = 0)<decides><transacts>: vector3=
        return vector3{}

    GetTaskPosition(?TargetIndex : int = 0)<decides><transacts>: vector3=
        return vector3{}
    
    GetNextAvailableIndex()<decides><transacts>: []int=
        return array{}

    CanPerformTask(?TargetIndex : int = 0)<transacts>: logic=
        return false

    GetTaskDuration(?TargetIndex : int = 0)<transacts>: float=
        return 0.0

    GetCurrentIncome(?TargetIndex : int = 0)<transacts>: float=
        return 0.0





#Simulator =============================================================================================================================================================

#Holds both an image and a color
Canvas_Background_Widget := class<concrete>:
    @editable{ToolTip := TT_Position} Position : CanvasPosition = CanvasPosition{}
    @editable UseImage : ?BaseImageWidget = false
    @editable UseColor : ?BaseColorWidget = false
    @editable BackgroundOpacity : type{_X : float where _X >= 0.0, _X <= 1.0} = 1.0


            #Returns the widget selected
    GetNewWidget() : widget=
        if(Img := UseImage?):
            NewWidget := Img.GetNewWidget()
            if(ImgBlock := texture_block[NewWidget]):
                CurrentTint := ImgBlock.GetTint()
                ImgBlock.SetTint(color{R := CurrentTint.R * BackgroundOpacity, G := CurrentTint.G * BackgroundOpacity, B := CurrentTint.B * BackgroundOpacity})
            return NewWidget
        else if(Col := UseColor?):
            NewWidget := Col.GetNewWidget()
            if(ColBlock := color_block[NewWidget]):
                ColBlock.SetOpacity(BackgroundOpacity)
            return NewWidget
        else:
            return canvas{}

OptionalZOrder(ZOrder : type{_X:int where 0 <= _X, _X <= 2147483647}) : ?CanvasPosition = option{CanvasPosition{MaybeZOrder := option{ZOrder}}}

#Different icon settings for an equippable
Equipable_Icon_Settings := class<concrete>:
    @editable PreEquipImgIdx : int = 0
    @editable PostEquipImgIdx : int = 0

#Settings for an equipable
TT_EquipableMainTrigger<localizes>:message = "The trigger that will be used to purchase the equipable (pet/weapon)"
TT_EquipableToggleEquipTrigger<localizes>:message = "The trigger that will be used to equip/unequip the equipable"
TT_EquipableEquipOrPurchaseTrigger<localizes>:message = "Optional trigger which if set, will equip the equipable if it is already owned, otherwise it will purchase it"
TT_EquipableUpgradeTrigger<localizes>:message = "The trigger that will be used to upgrade the equipable if the player meets the requirements"
TT_EquipableReforgeTrigger<localizes>:message = "if set, will randomly apply a reforge to the equipable if the player meets the requirements"
Base_Equipable_Triggers := class<concrete>:
    @editable{ToolTip := TT_EquipableMainTrigger} PurchaseTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_EquipableToggleEquipTrigger} ToggleEquipTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_EquipableUpgradeTrigger} UpgradeTrigger : trigger_device = trigger_device{}
    @editable{ToolTip := TT_EquipableReforgeTrigger} ReforgeTrigger : ?trigger_device = false
    @editable{ToolTip := TT_EquipableEquipOrPurchaseTrigger} EquipOrPurchaseTrigger : ?trigger_device = false

#Class for creating a custom UI Grid for an inventory system
CustomUIGrid := class():
    MainStackBox : stack_box = stack_box{Orientation := orientation.Vertical}
    GetGrid(ColSize : int, RowSize : int, RowSpacing : float, ColSpacing : float, Children : []widget):stack_box=
        CreateGrid(ColSize, RowSize, RowSpacing, ColSpacing, Children)
        return MainStackBox
    CreateGrid(ColSize : int, RowSize : int, RowSpacing : float, ColSpacing : float, Children : []widget):void=
        var Rows : []stack_box = array{}
        for(ColIndex := 0..RowSize - 1):
            Row := stack_box{Orientation := orientation.Horizontal}
            MainStackBox.AddWidget(
                stack_box_slot:
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
                    Padding := margin{Top := RowSpacing}
                    Widget := Row
            )
            set Rows += array{Row}
        for(RowIndex -> Row : Rows):
            for(Index := 0..ColSize - 1):
                ChildIndex : int = RowIndex * ColSize + Index
                if(Child := Children[ChildIndex]):
                    Row.AddWidget(
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Top
                        Padding := margin{Left :=ColSpacing, Right := ColSpacing}
                        Widget := Child
                    )
    GetCustomSpacedGrid(ColSize : int, RowSize : int, RowSpacing : float, ColSpacings : []float, Children : []widget):stack_box=
        CreateCustomSpacedGrid(ColSize, RowSize, RowSpacing, ColSpacings, Children)
        return MainStackBox
    CreateCustomSpacedGrid(ColSize : int, RowSize : int, RowSpacing : float, ColSpacings : []float, Children : []widget):void=
        var Rows : []stack_box = array{}
        for(ColIndex := 0..RowSize - 1):
            Row := stack_box{Orientation := orientation.Horizontal}
            MainStackBox.AddWidget(
                stack_box_slot:
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
                    Padding := margin{Top := RowSpacing}
                    Widget := Row
            )
            set Rows += array{Row}
        for(RowIndex -> Row : Rows):
            var CurrentColSpacing : float = 10.0
            for(Index := 0..ColSize - 1):
                if(ColSpacing := ColSpacings[Index]):
                    set CurrentColSpacing = ColSpacing
                ChildIndex : int = RowIndex * ColSize + Index
                if(Child := Children[ChildIndex]):
                    Row.AddWidget(
                    stack_box_slot:
                        HorizontalAlignment := horizontal_alignment.Center
                        VerticalAlignment := vertical_alignment.Top
                        Padding := margin{Left :=CurrentColSpacing}
                        Widget := Child
                    )

#A combine class for stat creators
TT_StatCreator<localizes>:message = "The stat creator device"
TT_GoalValue<localizes>:message = "The goal value of the stat creator"
Stat_Cost := class<concrete>:
    @editable{ToolTip := TT_StatCreator} StatCreator : stat_creator_device = stat_creator_device{}
    @editable{ToolTip := TT_GoalValue} GoalValue : float = 0.0

#Converts a price to an array of numbers
NumberToNumber(Price : float):[]float=
    var FinalArray : []float = array{}
    NumberString := RoundedString("",Price,2,"")
    for(Char : NumberString):
        Num := case(Char):
            '0' => 1.0 
            '1' => 2.0
            '2' => 3.0
            '3' => 4.0
            '4' => 5.0
            '5' => 6.0
            '6' => 7.0
            '7' => 8.0
            '8' => 9.0
            '9' => 10.0
            '$' => 11.0
            '.' => 12.0
            '+' => 13.0
            '-' => 14.0
            '*' => 15.0
            '/' => 16.0
            '%' => 17.0
            '=' => 18.0
            'K' => 19.0
            'M' => 20.0
            'B' => 21.0
            'T' => 22.0
            _ => 0.0
        set FinalArray += array{Num}
    return FinalArray

#Converts letters to the equivalent number for the letter material
StringToNumbers(String : string) : []float =
    var FinalArray : []float = array{}
    for(Char : String):
        Num := case(Char):
            ' ' => 0.0
            'a' => 1.0
            'A' => 1.0
            'b' => 2.0
            'B' => 2.0
            'c' => 3.0
            'C' => 3.0
            'd' => 4.0
            'D' => 4.0
            'e' => 5.0
            'E' => 5.0
            'f' => 6.0
            'F' => 6.0
            'g' => 7.0
            'G' => 7.0
            'h' => 8.0
            'H' => 8.0
            'i' => 9.0
            'I' => 9.0
            'j' => 10.0
            'J' => 10.0
            'k' => 11.0
            'K' => 11.0
            'l' => 12.0
            'L' => 12.0
            'm' => 13.0
            'M' => 13.0
            'n' => 14.0
            'N' => 14.0
            'o' => 15.0
            'O' => 15.0
            'p' => 16.0
            'P' => 16.0
            'q' => 17.0
            'Q' => 17.0
            'r' => 18.0
            'R' => 18.0
            's' => 19.0
            'S' => 19.0
            't' => 20.0
            'T' => 20.0
            'u' => 21.0
            'U' => 21.0
            'v' => 22.0
            'V' => 22.0
            'w' => 23.0 
            'W' => 23.0
            'x' => 24.0
            'X' => 24.0
            'y' => 25.0
            'Y' => 25.0
            'z' => 26.0
            'Z' => 26.0
            _ => 0.0
        set FinalArray += array{Num}
    return FinalArray

#A creative device that can be used to show different data indicator values
TT_DIV_FromIndex<localizes>:message = "What index to start from when deciding which data indicators should display when changed."
TT_DIV_ToIndex<localizes>:message = "What index to end at when deciding which data indicators should display when changed."
Data_Indicator_Viewer := class(creative_device):
    @editable{ToolTip := TT_ResourceManager} ResourceManager : Resource_Manager = Resource_Manager{}
    @editable{ToolTip := TT_DIV_FromIndex} FromIndex : int = 0
    @editable{ToolTip := TT_DIV_ToIndex} ToIndex : int = 0

    OnBegin<override>()<suspends>:void=
        Sleep(2.0)
        if(FirstAgent := GetPlayspace().GetPlayers()[0]):
            if(RP := ResourceManager.PlayersMap[FirstAgent]):
                for:
                    I := FromIndex..ToIndex
                    DI := RP.DataIndicators[I]
                do:
                    DI.Subscribe(OnChange)

    OnChange(Value : string, MAgent : ?agent):void=
        Print("========= Printing Data Indicator Values =========", ?Duration := 4.0)
        if(FirstAgent := GetPlayspace().GetPlayers()[0]):
            if(RP := ResourceManager.PlayersMap[FirstAgent]):
                for:
                    I := FromIndex..ToIndex
                    DI := RP.DataIndicators[I]
                do:
                    Print("{DI.ResourceName} : {DI.Value}", ?Duration := 4.0)