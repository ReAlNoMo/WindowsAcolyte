# PowerShell 7 -STA. Real WPF workspace with synthetic states; no system changes.
param([string]$PreviewDirectory)
$ErrorActionPreference='Stop'
if($PreviewDirectory){[void][IO.Directory]::CreateDirectory($PreviewDirectory)}
Add-Type -AssemblyName PresentationFramework
$root=Split-Path $PSScriptRoot -Parent
$script:checks=0
function Assert-Layout($Condition,$Message){if(-not $Condition){throw $Message};$script:checks++;"PASS: $Message"}
$tokens=$null;$errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'modules/05-GamingOptimizer.ps1'),[ref]$tokens,[ref]$errors)
if($errors.Count){throw ($errors.Message -join '; ')}
foreach($definition in $ast.FindAll({param($n)$n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -like 'Global:GO-*'},$true)){
    . ([scriptblock]::Create($definition.Extent.Text))
}
$assignment=$ast.Find({param($n)$n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -eq '$script:GO_tweaks'},$true)
$next=$ast.Find({param($n)$n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Global:GO-GetRiskColor'},$true)
. ([scriptblock]::Create($ast.Extent.Text.Substring($assignment.Extent.StartOffset,$next.Extent.StartOffset-$assignment.Extent.StartOffset)))
function Global:GO-ReadUsbBackup {param($Id) return $null}
function Global:GO-RenderInputExtras {[void]$script:GO_extraList.Items.Add('Synthetic pointer/update fixture')}
function Global:Get-PowerToolsBrush {param($Name) return $Global:PTS_Brush[$Name]}
function Global:Get-PowerToolsWindow {return $script:hostWindow}
function Get-LayoutTexts($Element){
    if($Element -is [Windows.Controls.TextBlock]){$Element.Text}
    $count=[Windows.Media.VisualTreeHelper]::GetChildrenCount($Element)
    for($i=0;$i -lt $count;$i++){Get-LayoutTexts ([Windows.Media.VisualTreeHelper]::GetChild($Element,$i))}
}
function Save-LayoutPreview($Element,[int]$Width,[int]$Height,[string]$Path){
    $bitmap=[Windows.Media.Imaging.RenderTargetBitmap]::new($Width,$Height,96,96,[Windows.Media.PixelFormats]::Pbgra32)
    $bitmap.Render($Element)
    $encoder=[Windows.Media.Imaging.PngBitmapEncoder]::new();$encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
    $stream=[IO.File]::Create($Path);try{$encoder.Save($stream)}finally{$stream.Dispose()}
}
function Get-VisibleIds {@($script:GO_tweaks | Where-Object {$script:GO_cardViews[$_.Id].Visibility -eq 'Visible'} | ForEach-Object Id)}
function Arrange-Workspace($View,[int]$Width,[int]$Height){
    $View.Measure([Windows.Size]::new($Width,$Height));$View.Arrange([Windows.Rect]::new(0,0,$Width,$Height));$View.UpdateLayout()
}
$shell=[Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'WindowsAcolyte.ps1'),[ref]$tokens,[ref]$errors)
$xamlAssignment=$shell.Find({param($n)$n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -match '^\[xml\]\$xaml$'},$true)
. ([scriptblock]::Create($xamlAssignment.Extent.Text))
$script:hostWindow=[Windows.Markup.XamlReader]::Load([System.Xml.XmlNodeReader]::new($xaml))
$states=@{}
foreach($t in $script:GO_tweaks){
    Assert-Layout ($t.SimpleShort -and $t.SimpleLong -and $t.ShortDesc -and $t.LongDesc -and $t.Impact) "Explanations retained: #$($t.Id)"
    $status=if($t.Id -in @(1,3,10,13,32)){'APPLIED'}elseif($t.Id -eq 24){'CHECK ERROR'}elseif($t.Id -eq 31){'UNAVAILABLE'}else{'MISSING'}
    $states[$t.Id]=@{Status=$status;Applied=$status -eq 'APPLIED';Message='Synthetic check information.'}
}
foreach($theme in @('PTS_Theme','PTS_ThemeDark')){
    $paletteAst=$shell.Find({param($n)$n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -eq ('$Global:'+$theme)},$true)
    $palette=& ([scriptblock]::Create($paletteAst.Right.Extent.Text))
    $Global:PTS_Brush=@{};foreach($key in $palette.Keys){$Global:PTS_Brush[$key]=[Windows.Media.BrushConverter]::new().ConvertFromString($palette[$key])}
    foreach($key in @('ScrollTrack','ScrollThumb','ScrollThumbActive')){$script:hostWindow.Resources["Dyn$key"]=$Global:PTS_Brush[$key]}
    $script:hostWindow.Resources.DynGamingRowHover=$Global:PTS_Brush.TweakRowHover
    $script:hostWindow.Resources.DynGamingExperimentalText=$Global:PTS_Brush.ExperimentalText
    foreach($width in @(540,900,1280)){
        $view=GO-NewWorkspace
        $view.Resources.MergedDictionaries.Add($script:hostWindow.Resources)
        $script:GO_hwText.Text="CPU: Example processor`nGPU: Example graphics`nRAM: 32 GB | Windows Build: 26100"
        GO-RenderList -States $states
        foreach($line in 1..8){GO-AddLog "Synthetic activity line $line" 'INFO'}
        Arrange-Workspace $view $width 700
        $headings=@($script:GO_tweakList.Items | Where-Object {$_ -is [Windows.Controls.TextBlock]})
        Assert-Layout ($script:GO_cardViews.Count -eq 38 -and $headings.Count -eq 9 -and @(Get-VisibleIds).Count -eq 38) "Complete list with nine headings: $theme/$width"
        Assert-Layout ((GO-GetCategory ($script:GO_tweaks | Where-Object Id -eq 37)) -eq 'Privacy' -and
            (GO-GetCategory ($script:GO_tweaks | Where-Object Id -eq 38)) -eq 'Network') "Experimental tasks are grouped by function: $theme/$width"
        $hover=$script:GO_cardViews[37].Style.Triggers[0]
        Assert-Layout ($hover.Property -eq [Windows.UIElement]::IsMouseOverProperty -and $hover.Value -eq $true -and
            $hover.Setters[0].Property -eq [Windows.Controls.Border]::BackgroundProperty -and
            $hover.Setters[0].Value.ResourceKey -eq 'DynGamingRowHover' -and
            $view.FindResource('DynGamingRowHover').Color -eq $Global:PTS_Brush.TweakRowHover.Color -and
            $script:GO_cardViews[37].Background.Color.A -eq 0) "Full-row mouse-over and transparent hit area use theme colors: $theme/$width"
        $hintWidth=$script:GO_cardViews[30].Child.ColumnDefinitions[4].ActualWidth
        Assert-Layout ($hintWidth -eq $(if($width -lt 660){0}else{84})) "Narrow rows reserve space for names: $theme/$width"
        foreach($id in @(24,30,37,38,39)){
            $name=$script:GO_cardViews[$id].Child.Children[2]
            $suffix=$name.Children[0]
            Assert-Layout ($suffix.Text -eq '(experimental)' -and $suffix.Foreground.Color -eq $Global:PTS_Brush.ExperimentalText.Color -and
                [Windows.Controls.DockPanel]::GetDock($suffix) -eq 'Right' -and $suffix.ActualWidth -le $name.ActualWidth) "Experimental suffix stays visible: #$id/$theme/$width"
        }
        Assert-Layout (-not $view.FindName('CategoryRail') -and -not $view.FindName('CategoryPicker')) "No category switching: $theme/$width"
        Assert-Layout (-not $script:GO_applyBtn.IsEnabled) "No automatic pending changes: $theme/$width"
        foreach($button in @('FaceitBtn','ValorantBtn','LoadProfileBtn','SaveProfileBtn','SelectAllBtn','SelectSafeBtn','SelectMediumBtn','SelectHighBtn','SelectNoneBtn','DisplayExperimentBtn','RecheckBtn','RevertBtn','FindBtn')){
            Assert-Layout ($view.FindName($button).Visibility -eq 'Visible') "Commands permanently visible: $button/$theme/$width"
        }
        Assert-Layout ($script:GO_logArea.Visibility -eq 'Visible' -and -not $view.FindName('LogExpander')) "Log is permanently visible: $theme/$width"
        Assert-Layout ($script:GO_logScroller.ActualHeight -eq 54 -and $script:GO_logBox.LineHeight -eq 18 -and $script:GO_logBox.LineStackingStrategy -eq 'BlockLineHeight') "Log viewport is exactly three text lines: $theme/$width"
        Assert-Layout ($script:GO_logBox.Text -like '*Synthetic activity line 1*' -and $script:GO_logBox.Text -like '*Synthetic activity line 8*') "Older log messages remain available by scrolling: $theme/$width"
        foreach($choice in @{SelectSafeBtn=0;SelectMediumBtn=1;SelectHighBtn=2;SelectAllBtn=-1}.GetEnumerator()){
            $view.FindName($choice.Key).RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
            $selected=@($script:GO_tweaks | Where-Object {$script:GO_checkboxes[$_.Id].IsChecked})
            $expected=@($script:GO_tweaks | Where-Object {
                -not $_.Optional -and $_.Id -ne 9 -and $script:GO_checkboxes[$_.Id].IsEnabled -and
                    ($choice.Value -eq -1 -or $_.Risk -eq $choice.Value)
            })
            Assert-Layout ($selected.Count -gt 0 -and ($selected.Id -join ',') -eq ($expected.Id -join ',')) "Eligible selections only: $($choice.Key)/$theme/$width"
        }
        $view.FindName('SelectNoneBtn').RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
        Assert-Layout (-not $script:GO_applyBtn.IsEnabled) "Selection clears: $theme/$width"
        foreach($t in $script:GO_tweaks){
            $row=$script:GO_cardViews[$t.Id]
            $risk=$row.Child.Children[3]
            $actions=$row.Child.Children[5]
            $risk.Measure([Windows.Size]::new([double]::PositiveInfinity,40))
            $labels=@('LOW RISK','MEDIUM RISK','HIGH RISK')
            Assert-Layout ($risk.Text -eq $labels[$t.Risk] -and $risk.DesiredSize.Width -le $row.Child.ColumnDefinitions[3].ActualWidth) "Full risk label visible: #$($t.Id)/$theme/$width"
            Assert-Layout ($row.Child.RowDefinitions.Count -eq 0 -and $row.ActualHeight -le 40) "One compact row: #$($t.Id)/$theme/$width"
            Assert-Layout ([object]::ReferenceEquals($risk.Foreground,(GO-GetRiskColor $t.Risk))) "Semantic risk color: #$($t.Id)/$theme/$width"
            Assert-Layout ($actions.Children.Count -eq 2 -and $actions.Children[1].Visibility -eq 'Visible') "Details and Reset rendered: #$($t.Id)/$theme/$width"
            Assert-Layout ($actions.Children[1].IsEnabled -eq ($states[$t.Id].Applied -and -not $t.Optional)) "Reset eligibility: #$($t.Id)/$theme/$width"
        }
        $script:GO_checkboxes[12].IsChecked=$true
        $script:GO_checkboxes[9].IsChecked=$true
        $script:GO_search.Text='AutoGameModeEnabled'
        $view.FindName('FindBtn').RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
        Assert-Layout ($script:GO_logBox.Text -like '*Match 1/1:*Windows Game Mode*' -and @(Get-VisibleIds).Count -eq 38) "Technical search jumps without filtering: $theme/$width"
        $script:GO_statusFilter.SelectedIndex=1
        GO-FindNext
        Assert-Layout ($script:GO_logBox.Text -like '*No tweaks match the search and status.*' -and @(Get-VisibleIds).Count -eq 38) "Status narrows search without hiding buttons: $theme/$width"
        $view.FindName('ClearSearchBtn').RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
        GO-RenderList -States $states
        Assert-Layout ($script:GO_checkboxes[9].IsChecked -and $script:GO_checkboxes[12].IsChecked) "Recheck retains pending choices: $theme/$width"
        Assert-Layout (-not $script:GO_checkboxes[1].IsEnabled -and $script:GO_checkboxes[1].Parent.Children[0].Child.Text -eq 'APPLIED') "OFF target stays APPLIED: $theme/$width"
        Assert-Layout ($script:GO_checkboxes[9].Parent.Children[0].Child.Text -eq 'ALTERNATIVE') "Mutually exclusive alternative: $theme/$width"
        Assert-Layout (-not $script:GO_checkboxes[24].IsEnabled -and -not $script:GO_checkboxes[31].IsEnabled) "Unavailable and check errors blocked: $theme/$width"
        $script:GO_checkboxes[2].IsChecked=$true
        $view.FindName('FaceitBtn').RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
        Assert-Layout (-not $script:GO_checkboxes[2].IsChecked -and $script:GO_checkboxes[12].IsChecked -and $script:GO_logBox.Text -like '*OFF target already present:*Memory integrity*') "FACEIT removes pending conflict and reports an applied OFF target: $theme/$width"
        $pendingStates=$states.Clone()
        $pendingStates[1]=@{Status='MISSING';Applied=$false;Message='Synthetic missing state.'}
        GO-RenderList -States $pendingStates
        $script:GO_checkboxes[1].IsChecked=$true
        $script:GO_checkboxes[2].IsChecked=$true
        $view.FindName('ValorantBtn').RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
        Assert-Layout (-not $script:GO_checkboxes[1].IsChecked -and -not $script:GO_checkboxes[2].IsChecked -and $script:GO_checkboxes[9].IsChecked -and $script:GO_checkboxes[12].IsChecked) "Vanguard clears only conflict selections: $theme/$width"
        $details=GO-CreateDetailWindow ($script:GO_tweaks | Where-Object Id -eq 12)
        $detailContent=$details.Content.Children[0].Content
        $expanders=@($detailContent.Children | Where-Object {$_ -is [Windows.Controls.Expander]})
        Assert-Layout ($expanders.Count -eq 2 -and -not $expanders[1].IsExpanded -and $expanders[1].Content.Text -like '*HwSchMode*') "Technical details available without replacing the list: $theme/$width"
        Assert-Layout ($details.TryFindResource([Windows.Controls.Primitives.ScrollBar]) -eq $script:hostWindow.TryFindResource([Windows.Controls.Primitives.ScrollBar])) "Details inherits the app scroll style: $theme/$width"
        $details.Close()
        Arrange-Workspace $view $width 400
        $footer=$view.FindName('EstimateBar');$point=$footer.TranslatePoint([Windows.Point]::new(0,0),$view)
        Assert-Layout ($point.Y -ge 0 -and ($point.Y+$footer.ActualHeight) -le 400) "Fixed actions inside short viewport: $theme/$width"
        $review=GO-CreateReviewWindow @($script:GO_tweaks | Where-Object Id -in @(9,12))
        $review.Content.Measure([Windows.Size]::new(640,570));$review.Content.Arrange([Windows.Rect]::new(0,0,640,570));$review.Content.UpdateLayout()
        $texts=@(Get-LayoutTexts $review.Content)
        Assert-Layout (@($texts | Where-Object {$_ -like '*Replaces AAA*'}).Count -eq 1 -and 'BACKUP OPTIONS' -in $texts) "Review includes effects and backup choices: $theme/$width"
        $review.Close()
        # Bind the actual production apply handler; cancellation must precede any IO.
        $handler=$ast.Find({param($n)$n -is [Management.Automation.Language.InvokeMemberExpressionAst] -and $n.Expression.Extent.Text -eq '$script:GO_applyBtn' -and $n.Member.Value -eq 'Add_Click'},$true)
        . ([scriptblock]::Create($handler.Extent.Text))
        function Global:GO-ConfirmSelection {param($Selected) $script:reviewedIds=@($Selected.Id);return $false}
        function Global:GO-CreateBackup {throw 'Unexpected backup IO'}
        function Global:GO-ApplyVerifiedTweak {throw 'Unexpected system IO'}
        $script:GO_applyBtn.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
        Assert-Layout (($script:reviewedIds -join ',') -eq '9,12') "Cancel review applies nothing: $theme/$width"
        if($PreviewDirectory){
            $script:GO_listScroller.ScrollToTop()
            Arrange-Workspace $view $width 700
            Save-LayoutPreview $view $width 700 (Join-Path $PreviewDirectory "$theme-$width.png")
        }
        # Exercise the actual shell ScrollViewer/ContentControl hierarchy, including its margins.
        $outer=$script:hostWindow.FindName('ContentScroller');$hostContent=$script:hostWindow.FindName('ContentHost')
        $outer.VerticalScrollBarVisibility='Disabled';$hostContent.Content=$view
        $outer.Measure([Windows.Size]::new($width,500));$outer.Arrange([Windows.Rect]::new(0,0,$width,500));$outer.UpdateLayout()
        $footerPoint=$view.FindName('EstimateBar').TranslatePoint([Windows.Point]::new(0,0),$outer)
        Assert-Layout ($footerPoint.Y -ge 0 -and ($footerPoint.Y+$view.FindName('EstimateBar').ActualHeight) -le 500) "Actions remain in actual shell viewport: $theme/$width"
        $hostContent.Content=$null
    }
}
"PASS: $script:checks layout/navigation assertions"
