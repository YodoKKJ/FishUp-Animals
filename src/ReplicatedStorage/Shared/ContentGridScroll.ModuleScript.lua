local Grid={}
function Grid.Attach(frame,config)
 config=config or {}
 assert(frame:IsA("ScrollingFrame"),"ScrollingFrame required")
 local layout=assert(frame:FindFirstChildOfClass("UIGridLayout"),"UIGridLayout required")
 local columns=config.Columns or 3
 local maxRows=config.MaxVisibleRows or 2
 local minRows=math.min(config.MinVisibleRows or 1,maxRows)
 local cellHeight=config.CellHeight or layout.CellSize.Y.Offset
 local gapX=layout.CellPadding.X.Offset
 local gapY=layout.CellPadding.Y.Offset
 local padding=config.Padding or 10
 local gutter=config.ScrollGutter or 12
 local width=config.Width or frame.Size.X.Offset
 local cellWidth=config.CellWidth or math.floor((width-2*padding-gutter-(columns-1)*gapX)/columns)
 assert(columns>=1 and maxRows>=1 and cellHeight>0 and cellWidth>0,"Invalid grid dimensions")
 layout.FillDirection=Enum.FillDirection.Horizontal
 layout.FillDirectionMaxCells=columns
 layout.CellSize=UDim2.fromOffset(cellWidth,cellHeight)
 local pad=frame:FindFirstChildOfClass("UIPadding") or Instance.new("UIPadding")
 pad.PaddingLeft=UDim.new(0,padding) pad.PaddingRight=UDim.new(0,padding+gutter)
 pad.PaddingTop=UDim.new(0,padding) pad.PaddingBottom=UDim.new(0,padding)
 pad.Parent=frame
 frame.AutomaticCanvasSize=Enum.AutomaticSize.None
 frame.ScrollingEnabled=true frame.ScrollingDirection=Enum.ScrollingDirection.Y
 frame.ClipsDescendants=true
 frame.ScrollBarThickness=config.ScrollBarThickness or 7
 frame.ScrollBarImageColor3=config.ScrollBarColor or Color3.fromRGB(87,210,224)
 frame.VerticalScrollBarInset=Enum.ScrollBarInset.None
 frame.HorizontalScrollBarInset=Enum.ScrollBarInset.None
 frame.Active=true
 local view={Frame=frame}
 function view:Update(count,reset)
  count=math.max(0,math.floor(count))
  local rows=math.max(1,math.ceil(count/columns))
  local shown=math.clamp(rows,minRows,maxRows)
  local content=rows*cellHeight+(rows-1)*gapY+2*padding
  local height=shown*cellHeight+(shown-1)*gapY+2*padding
  frame.Size=UDim2.new(frame.Size.X.Scale,frame.Size.X.Offset,0,height)
  frame.CanvasSize=UDim2.fromOffset(0,content)
  local y=reset and 0 or math.clamp(frame.CanvasPosition.Y,0,math.max(0,content-height))
  frame.CanvasPosition=Vector2.new(0,y)
  self.Height=height self.ContentHeight=content self.Rows=rows self.Overflow=rows>shown
  return height
 end
 function view:Reset() frame.CanvasPosition=Vector2.zero end
 view:Update(0,true)
 return view
end
return Grid
