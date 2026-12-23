# =============================================================================
#  part 4   the window
# =============================================================================

# The look: calm, light, and one color per page. The page's color is on its button in the
# sidebar, on the big icon next to its title, and on its buttons and marks.
$script:Themes = @{
    light = @{ Bg = '#F1F5FB'; Side = '#E4EBF6'; Panel = '#FFFFFF'; Raised = '#EAF0F8'; Hover = '#DCE5F2'; Line = '#DCE4F0'; Edge = '#C4CFE0'; Text = '#172033'; Muted = '#55617A'
               OnCyan = '#FFFFFF'; Magenta = '#C9237B'; Green = '#1B7A3D'; GreenSoft = '#E0F4E6'; Amber = '#8A5A00'; AmberSoft = '#FBEFD3'; Red = '#B3261E'; RedSoft = '#FCE6E4'; Shade = '#8C1B2740' }
    dark  = @{ Bg = '#131822'; Side = '#0E121A'; Panel = '#1D2430'; Raised = '#2A3342'; Hover = '#354053'; Line = '#2C3646'; Edge = '#45526A'; Text = '#EDF1F8'; Muted = '#A6B1C5'
               OnCyan = '#10151E'; Magenta = '#FE9AC2'; Green = '#6FD08A'; GreenSoft = '#1C3A28'; Amber = '#F2BE5C'; AmberSoft = '#40331A'; Red = '#F69A92'; RedSoft = '#46262A'; Shade = '#B3080B11' }
}

# The color of each page: Tile (with a white icon on it) is the same in both themes, then
# for buttons and links: the color, the color under the mouse, and a soft background
$script:PageColors = @{
    home    = @{ Tile = '#217BF4'; light = @('#0062D5', '#0253B0', '#E3EEFE'); dark = @('#96C0FE', '#B6D3FE', '#1D3559') }
    apps    = @{ Tile = '#9657E8'; light = @('#8444D3', '#7030BC', '#EFE9FE'); dark = @('#C9ACFF', '#D9C6FF', '#3B2C55') }
    tweaks  = @{ Tile = '#D05A00'; light = @('#B04A00', '#963E00', '#FEE8DD'); dark = @('#F6A982', '#FEC1A4', '#4E2B19') }
    clean   = @{ Tile = '#059486'; light = @('#03766A', '#006357', '#DEF2EE'); dark = @('#86CEC2', '#A5DED5', '#193C37') }
    startup = @{ Tile = '#229944'; light = @('#017A2E', '#036525', '#E1F3E2'); dark = @('#91D09A', '#AEE0B4', '#203D25') }
    bloat   = @{ Tile = '#DE3C37'; light = @('#C62525', '#AE0A14', '#FFE9E6'); dark = @('#FFA196', '#FEBFB7', '#542521') }
    games   = @{ Tile = '#D83486'; light = @('#C01C74', '#A80063', '#FEE7F0'); dark = @('#FE9AC2', '#FFBAD4', '#522337') }
    net     = @{ Tile = '#058EAF'; light = @('#00728D', '#035E75', '#DDF1F8'); dark = @('#81CAE3', '#A2DBF0', '#173B46') }
    repair  = @{ Tile = '#6F6DE8'; light = @('#5B57D2', '#4A44BA', '#E9EBFF'); dark = @('#B1B7FE', '#C7CDFF', '#2F3155') }
    windows = @{ Tile = '#0587CE'; light = @('#026DA8', '#005B8C', '#DEEFFE'); dark = @('#88C5F5', '#A7D7FF', '#1B384E') }
    about   = @{ Tile = '#6B7A90'; light = @('#5B687B', '#4A5669', '#E8ECF2'); dark = @('#B5BECC', '#CAD2DD', '#32363C') }
}

$script:Xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        xmlns:shell="clr-namespace:System.Windows.Shell;assembly=PresentationFramework" xmlns:sys="clr-namespace:System;assembly=mscorlib"
        Title="RigCare" Width="1180" Height="780" MinWidth="940" MinHeight="600" WindowStartupLocation="CenterScreen"
        Background="{DynamicResource cBg}" Foreground="{DynamicResource cText}" FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="15"
        UseLayoutRounding="True" SnapsToDevicePixels="True" TextOptions.TextFormattingMode="Display">
  <shell:WindowChrome.WindowChrome>
    <shell:WindowChrome CaptionHeight="40" ResizeBorderThickness="6" GlassFrameThickness="0,0,0,1" CornerRadius="0" UseAeroCaptionButtons="False"/>
  </shell:WindowChrome.WindowChrome>
  <Window.Resources>
    <FontFamily x:Key="Head">Segoe UI Variable Display, Segoe UI</FontFamily>
    <FontFamily x:Key="Icons">Segoe Fluent Icons, Segoe MDL2 Assets</FontFamily>
    <!-- how many cards fit next to each other: set when the window changes its size -->
    <sys:Int32 x:Key="nCols">2</sys:Int32>
    <sys:Int32 x:Key="nApps">2</sys:Int32>
    <sys:Int32 x:Key="nJobs">3</sys:Int32>

    <Style x:Key="Focus"><Setter Property="Control.Template"><Setter.Value><ControlTemplate>
      <Rectangle Margin="-3" RadiusX="10" RadiusY="10" Stroke="{DynamicResource cText}" StrokeThickness="2"/></ControlTemplate></Setter.Value></Setter></Style>

    <Style TargetType="TextBlock"><Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style x:Key="H1" TargetType="TextBlock"><Setter Property="FontFamily" Value="{StaticResource Head}"/><Setter Property="FontSize" Value="30"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="TextOptions.TextFormattingMode" Value="Ideal"/></Style>
    <Style x:Key="H2" TargetType="TextBlock"><Setter Property="FontFamily" Value="{StaticResource Head}"/><Setter Property="FontSize" Value="18"/><Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style x:Key="Muted" TargetType="TextBlock"><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="FontSize" Value="14"/></Style>
    <Style x:Key="Lead" TargetType="TextBlock"><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="MaxWidth" Value="640"/>
      <Setter Property="HorizontalAlignment" Value="Left"/><Setter Property="Margin" Value="0,2,0,0"/><Setter Property="LineHeight" Value="21"/></Style>
    <Style x:Key="Icon" TargetType="TextBlock"><Setter Property="FontFamily" Value="{StaticResource Icons}"/><Setter Property="FontSize" Value="16"/><Setter Property="VerticalAlignment" Value="Center"/></Style>

    <!-- the page's icon next to its title -->
    <Style x:Key="HeadTile" TargetType="Border"><Setter Property="DockPanel.Dock" Value="Left"/><Setter Property="Width" Value="60"/><Setter Property="Height" Value="60"/><Setter Property="CornerRadius" Value="17"/><Setter Property="Background" Value="{DynamicResource cTile}"/>
      <Setter Property="VerticalAlignment" Value="Top"/><Setter Property="Margin" Value="0,2,18,0"/></Style>
    <Style x:Key="HeadIcon" TargetType="TextBlock" BasedOn="{StaticResource Icon}"><Setter Property="FontSize" Value="30"/><Setter Property="Foreground" Value="#FFFFFF"/><Setter Property="HorizontalAlignment" Value="Center"/></Style>
    <!-- the icon of one thing in a list -->
    <Style x:Key="Tile" TargetType="Border"><Setter Property="Width" Value="40"/><Setter Property="Height" Value="40"/><Setter Property="CornerRadius" Value="11"/><Setter Property="Background" Value="{DynamicResource cTint}"/></Style>
    <Style x:Key="TileIcon" TargetType="TextBlock" BasedOn="{StaticResource Icon}"><Setter Property="FontSize" Value="20"/><Setter Property="Foreground" Value="{DynamicResource cCyan}"/><Setter Property="HorizontalAlignment" Value="Center"/></Style>
    <Style x:Key="GroupIcon" TargetType="TextBlock" BasedOn="{StaticResource Icon}"><Setter Property="DockPanel.Dock" Value="Left"/><Setter Property="FontSize" Value="19"/><Setter Property="Foreground" Value="{DynamicResource cCyan}"/><Setter Property="Margin" Value="2,4,11,0"/><Setter Property="VerticalAlignment" Value="Top"/></Style>

    <Style TargetType="ToolTip"><Setter Property="Background" Value="{DynamicResource cPanel}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="BorderBrush" Value="{DynamicResource cEdge}"/>
      <Setter Property="MaxWidth" Value="360"/><Setter Property="Padding" Value="10,6"/></Style>

    <!-- buttons -->
    <Style x:Key="BtnBase" TargetType="Button">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Padding" Value="15,8"/>
      <Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="Background" Value="{DynamicResource cPanel}"/><Setter Property="BorderBrush" Value="{DynamicResource cEdge}"/>
      <Setter Property="BorderThickness" Value="1"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="FontSize" Value="14"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="9" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" Padding="{TemplateBinding Padding}">
          <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.75"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.45"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="Button" BasedOn="{StaticResource BtnBase}"><Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></Trigger></Style.Triggers></Style>
    <!-- a button with an icon in front of its text: the icon is in Uid -->
    <ControlTemplate x:Key="WithIcon" TargetType="Button">
      <Border x:Name="b" CornerRadius="9" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" Padding="{TemplateBinding Padding}">
        <DockPanel HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"><TextBlock x:Name="i" Style="{StaticResource Icon}" Text="{TemplateBinding Uid}" Foreground="{TemplateBinding Foreground}" Margin="0,1,9,0"/><ContentPresenter VerticalAlignment="Center"/></DockPanel></Border>
      <ControlTemplate.Triggers><Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.75"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.45"/></Trigger></ControlTemplate.Triggers></ControlTemplate>
    <Style x:Key="IconBtn" TargetType="Button" BasedOn="{StaticResource BtnBase}"><Setter Property="Template" Value="{StaticResource WithIcon}"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="PrimaryPlain" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="{DynamicResource cCyan}"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Foreground" Value="{DynamicResource cOnCyan}"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Padding" Value="19,11"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cCyanHot}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource PrimaryPlain}"><Setter Property="Template" Value="{StaticResource WithIcon}"/></Style>
    <!-- the button of one line or card: the page's color, but quiet until the mouse is on it -->
    <Style x:Key="Soft" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="{DynamicResource cTint}"/><Setter Property="BorderBrush" Value="Transparent"/><Setter Property="Foreground" Value="{DynamicResource cCyan}"/><Setter Property="FontWeight" Value="SemiBold"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cCyan}"/><Setter Property="Foreground" Value="{DynamicResource cOnCyan}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="Quiet" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="Transparent"/><Setter Property="BorderBrush" Value="Transparent"/><Setter Property="Foreground" Value="{DynamicResource cCyan}"/><Setter Property="Padding" Value="9,7"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cTint}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="Danger" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="BorderBrush" Value="{DynamicResource cRed}"/><Setter Property="Foreground" Value="{DynamicResource cRed}"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="Cap" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Width" Value="46"/><Setter Property="Height" Value="32"/><Setter Property="Padding" Value="0"/><Setter Property="Background" Value="Transparent"/><Setter Property="BorderThickness" Value="0"/>
      <Setter Property="FontFamily" Value="{StaticResource Icons}"/><Setter Property="FontSize" Value="10"/><Setter Property="VerticalAlignment" Value="Top"/><Setter Property="Cursor" Value="Arrow"/><Setter Property="IsTabStop" Value="False"/>
      <Setter Property="shell:WindowChrome.IsHitTestVisibleInChrome" Value="True"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></Trigger></Style.Triggers></Style>

    <!-- sidebar: every page has its own colored icon -->
    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="GroupName" Value="nav"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="12,1"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="10" Background="Transparent" BorderThickness="1" BorderBrush="Transparent" Padding="7,4"><DockPanel>
          <Border Width="28" Height="28" CornerRadius="8" Background="{TemplateBinding Background}" Margin="0,0,12,0"><TextBlock Style="{StaticResource Icon}" Text="{TemplateBinding Uid}" Foreground="#FFFFFF" HorizontalAlignment="Center"/></Border>
          <ContentPresenter VerticalAlignment="Center"/></DockPanel></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cHover}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cPanel}"/><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cLine}"/><Setter Property="FontWeight" Value="SemiBold"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- the two halves of the light and dark switch -->
    <Style x:Key="Half" TargetType="RadioButton">
      <Setter Property="GroupName" Value="theme"/><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="FontSize" Value="14"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="8" Background="Transparent" BorderThickness="1" BorderBrush="Transparent" Padding="0,5"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
          <TextBlock x:Name="i" Style="{StaticResource Icon}" Text="{TemplateBinding Uid}" Margin="0,0,7,0"/><ContentPresenter VerticalAlignment="Center"/></StackPanel></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="{DynamicResource cText}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cPanel}"/><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cLine}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="FontWeight" Value="SemiBold"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- filter tabs -->
    <Style x:Key="Chip" TargetType="RadioButton">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,6,6"/><Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="FontSize" Value="14"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="15" Background="{DynamicResource cPanel}" BorderThickness="1" BorderBrush="{DynamicResource cLine}" Padding="12,4,12,5"><ContentPresenter/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cHover}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cCyan}"/><Setter TargetName="b" Property="BorderThickness" Value="0"/><Setter TargetName="b" Property="Padding" Value="13,5,13,6"/>
            <Setter Property="Foreground" Value="{DynamicResource cOnCyan}"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- tick box -->
    <Style TargetType="CheckBox">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="BorderBrush" Value="{DynamicResource cMuted}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox"><DockPanel Background="Transparent">
        <Border x:Name="b" Width="22" Height="22" CornerRadius="6" BorderThickness="1.5" BorderBrush="{TemplateBinding BorderBrush}" Background="{DynamicResource cPanel}" VerticalAlignment="Center">
          <TextBlock x:Name="k" Text="&#xE73E;" FontFamily="{StaticResource Icons}" FontSize="14" Foreground="{DynamicResource cOnCyan}" HorizontalAlignment="Center" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5" Visibility="Hidden"/></Border>
        <ContentPresenter Margin="10,0,0,0" VerticalAlignment="Center"/></DockPanel>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cCyan}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cCyan}"/><Setter TargetName="b" Property="BorderThickness" Value="0"/><Setter TargetName="k" Property="Visibility" Value="Visible"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- on / off switch -->
    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="VerticalAlignment" Value="Center"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <Border x:Name="b" Width="46" Height="26" CornerRadius="13" BorderThickness="1.5" BorderBrush="{DynamicResource cMuted}" Background="Transparent">
          <Ellipse x:Name="k" Width="14" Height="14" Fill="{DynamicResource cMuted}" HorizontalAlignment="Left" Margin="5,0"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cText}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cCyan}"/><Setter TargetName="b" Property="BorderThickness" Value="0"/>
            <Setter TargetName="k" Property="Fill" Value="{DynamicResource cOnCyan}"/><Setter TargetName="k" Property="HorizontalAlignment" Value="Right"/><Setter TargetName="k" Property="Margin" Value="6,0"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- search box -->
    <Style TargetType="TextBox">
      <Setter Property="Background" Value="{DynamicResource cPanel}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="CaretBrush" Value="{DynamicResource cText}"/><Setter Property="FontSize" Value="14"/>
      <Setter Property="BorderBrush" Value="{DynamicResource cEdge}"/><Setter Property="Padding" Value="34,0,10,0"/><Setter Property="Height" Value="40"/><Setter Property="VerticalContentAlignment" Value="Center"/><Setter Property="SelectionBrush" Value="{DynamicResource cCyan}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox">
        <Border x:Name="b" CornerRadius="10" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1.5"><Grid>
          <TextBlock Style="{StaticResource Icon}" Text="&#xE721;" FontSize="15" Foreground="{DynamicResource cMuted}" Margin="12,1,0,0" HorizontalAlignment="Left" IsHitTestVisible="False"/>
          <TextBlock Text="{TemplateBinding Uid}" Foreground="{DynamicResource cMuted}" Margin="37,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False" x:Name="h" Visibility="Collapsed" TextWrapping="NoWrap"/>
          <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="{TemplateBinding VerticalContentAlignment}"/></Grid></Border>
        <ControlTemplate.Triggers><Trigger Property="Text" Value=""><Setter TargetName="h" Property="Visibility" Value="Visible"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cCyan}"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter></Style>

    <Style TargetType="ProgressBar"><Setter Property="Height" Value="8"/><Setter Property="Foreground" Value="{DynamicResource cCyan}"/><Setter Property="Background" Value="{DynamicResource cRaised}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ProgressBar"><Border CornerRadius="4" Background="{TemplateBinding Background}" ClipToBounds="True"><Grid x:Name="PART_Track">
        <Border x:Name="PART_Indicator" CornerRadius="4" HorizontalAlignment="Left" Background="{TemplateBinding Foreground}"/></Grid></Border></ControlTemplate></Setter.Value></Setter></Style>

    <!-- slim scroll bar -->
    <Style x:Key="Thumb" TargetType="Thumb"><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Thumb"><Border x:Name="t" CornerRadius="3" Margin="3,0" Background="{DynamicResource cEdge}"/>
      <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="t" Property="Background" Value="{DynamicResource cMuted}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
    <Style x:Key="PageBtn" TargetType="RepeatButton"><Setter Property="Focusable" Value="False"/><Setter Property="IsTabStop" Value="False"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate></Setter.Value></Setter></Style>
    <Style TargetType="ScrollBar"><Setter Property="Width" Value="12"/><Setter Property="Background" Value="Transparent"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar">
      <Grid Background="Transparent"><Track x:Name="PART_Track" IsDirectionReversed="True">
        <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource PageBtn}" Command="ScrollBar.PageUpCommand"/></Track.DecreaseRepeatButton>
        <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource PageBtn}" Command="ScrollBar.PageDownCommand"/></Track.IncreaseRepeatButton>
        <Track.Thumb><Thumb Style="{StaticResource Thumb}"/></Track.Thumb></Track></Grid></ControlTemplate></Setter.Value></Setter></Style>

    <Style x:Key="Page" TargetType="ScrollViewer"><Setter Property="VerticalScrollBarVisibility" Value="Auto"/><Setter Property="HorizontalScrollBarVisibility" Value="Disabled"/><Setter Property="Focusable" Value="False"/><Setter Property="PanningMode" Value="VerticalOnly"/></Style>
    <!-- a long list that scrolls by itself: only the lines on the screen (and a few more) are drawn -->
    <Style x:Key="Long" TargetType="ItemsControl"><Setter Property="Focusable" Value="False"/><Setter Property="Tag" Value="long"/>
      <Setter Property="VirtualizingPanel.IsVirtualizing" Value="True"/><Setter Property="VirtualizingPanel.VirtualizationMode" Value="Recycling"/><Setter Property="VirtualizingPanel.ScrollUnit" Value="Pixel"/>
      <Setter Property="ItemsPanel"><Setter.Value><ItemsPanelTemplate><VirtualizingStackPanel/></ItemsPanelTemplate></Setter.Value></Setter>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ItemsControl"><ScrollViewer x:Name="Scroll" Style="{StaticResource Page}" CanContentScroll="True"><ItemsPresenter/></ScrollViewer></ControlTemplate></Setter.Value></Setter></Style>
    <!-- a white card. The line under it is a little thicker, so it lies on the page. -->
    <Style x:Key="Panel" TargetType="Border"><Setter Property="Background" Value="{DynamicResource cPanel}"/><Setter Property="CornerRadius" Value="13"/><Setter Property="BorderThickness" Value="1,1,1,2"/><Setter Property="BorderBrush" Value="{DynamicResource cLine}"/></Style>
    <Style x:Key="Row" TargetType="Border"><Setter Property="Padding" Value="18,13"/><Setter Property="BorderBrush" Value="{DynamicResource cLine}"/><Setter Property="BorderThickness" Value="0,0,0,1"/><Setter Property="Background" Value="Transparent"/>
      <Style.Triggers><DataTrigger Binding="{Binding [Last]}" Value="True"><Setter Property="BorderThickness" Value="0"/></DataTrigger></Style.Triggers></Style>

    <!-- the small word next to a name: Installed, Recommended, In use -->
    <Style x:Key="Badge" TargetType="TextBlock"><Setter Property="FontSize" Value="13"/><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="TextWrapping" Value="Wrap"/>
      <Style.Triggers><DataTrigger Binding="{Binding [BadgeKind]}" Value="good"><Setter Property="Foreground" Value="{DynamicResource cGreen}"/></DataTrigger>
        <DataTrigger Binding="{Binding [BadgeKind]}" Value="warn"><Setter Property="Foreground" Value="{DynamicResource cAmber}"/></DataTrigger>
        <DataTrigger Binding="{Binding [BadgeKind]}" Value="bad"><Setter Property="Foreground" Value="{DynamicResource cRed}"/></DataTrigger></Style.Triggers></Style>
    <Style x:Key="BadgeBox" TargetType="Border"><Setter Property="CornerRadius" Value="10"/><Setter Property="Padding" Value="9,1,9,2"/><Setter Property="Background" Value="{DynamicResource cRaised}"/><Setter Property="VerticalAlignment" Value="Center"/>
      <Style.Triggers><DataTrigger Binding="{Binding [BadgeKind]}" Value="good"><Setter Property="Background" Value="{DynamicResource cGreenSoft}"/></DataTrigger>
        <DataTrigger Binding="{Binding [BadgeKind]}" Value="warn"><Setter Property="Background" Value="{DynamicResource cAmberSoft}"/></DataTrigger>
        <DataTrigger Binding="{Binding [BadgeKind]}" Value="bad"><Setter Property="Background" Value="{DynamicResource cRedSoft}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Badge]}" Value=""><Setter Property="Visibility" Value="Collapsed"/></DataTrigger></Style.Triggers></Style>

    <!-- the picture of a line: a logo, an icon, or a letter -->
    <DataTemplate x:Key="Pic"><Grid Width="40" Height="40">
      <Border Style="{StaticResource Tile}" Visibility="{Binding [LetterVis]}"><Grid><TextBlock Style="{StaticResource TileIcon}" Text="{Binding [Glyph]}"/>
        <TextBlock Text="{Binding [Letter]}" FontFamily="{StaticResource Head}" FontSize="18" FontWeight="SemiBold" Foreground="{DynamicResource cCyan}" HorizontalAlignment="Center" VerticalAlignment="Center"/></Grid></Border>
      <Image Source="{Binding [Icon]}" Width="36" Height="36" RenderOptions.BitmapScalingMode="HighQuality"/></Grid></DataTemplate>

    <!-- mark in front of a check: ok, warn, bad, info -->
    <Style x:Key="MarkBox" TargetType="Border"><Setter Property="Width" Value="26"/><Setter Property="Height" Value="26"/><Setter Property="CornerRadius" Value="13"/><Setter Property="VerticalAlignment" Value="Top"/><Setter Property="Background" Value="{DynamicResource cRaised}"/>
      <Style.Triggers>
        <DataTrigger Binding="{Binding [Kind]}" Value="ok"><Setter Property="Background" Value="{DynamicResource cGreenSoft}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="warn"><Setter Property="Background" Value="{DynamicResource cAmberSoft}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="bad"><Setter Property="Background" Value="{DynamicResource cRedSoft}"/></DataTrigger></Style.Triggers></Style>
    <Style x:Key="Mark" TargetType="TextBlock" BasedOn="{StaticResource Icon}"><Setter Property="Text" Value="&#xE946;"/><Setter Property="FontSize" Value="14"/><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="HorizontalAlignment" Value="Center"/>
      <Style.Triggers>
        <DataTrigger Binding="{Binding [Kind]}" Value="ok"><Setter Property="Text" Value="&#xE73E;"/><Setter Property="Foreground" Value="{DynamicResource cGreen}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="warn"><Setter Property="Text" Value="&#xE7BA;"/><Setter Property="Foreground" Value="{DynamicResource cAmber}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="bad"><Setter Property="Text" Value="&#xE711;"/><Setter Property="Foreground" Value="{DynamicResource cRed}"/></DataTrigger></Style.Triggers></Style>
    <DataTemplate x:Key="CheckRow"><Border Style="{StaticResource Row}" Padding="18,12"><DockPanel>
      <Border Style="{StaticResource MarkBox}" Margin="0,-3,14,-3"><TextBlock Style="{StaticResource Mark}"/></Border>
      <Button DockPanel.Dock="Right" Style="{StaticResource Soft}" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" Visibility="{Binding [CmdVis]}" Margin="12,-2,0,-2" AutomationProperties.HelpText="{Binding [Name]}"/>
      <StackPanel VerticalAlignment="Center"><TextBlock Text="{Binding [Name]}" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/></StackPanel></DockPanel></Border></DataTemplate>

    <!-- one of the files games need: its picture, and the same marks -->
    <DataTemplate x:Key="FileRow"><Border Style="{StaticResource Panel}" Padding="14,12,16,12" Margin="0,0,12,12"><DockPanel>
      <Border Style="{StaticResource Tile}" Width="46" Height="46" CornerRadius="13" Background="{DynamicResource cTile}" Margin="0,0,14,0" VerticalAlignment="Center"><TextBlock Text="{Binding [Letter]}" Foreground="#FFFFFF" FontFamily="{StaticResource Head}" FontWeight="Bold" FontSize="16" HorizontalAlignment="Center" VerticalAlignment="Center" TextWrapping="NoWrap"/></Border>
      <Border DockPanel.Dock="Right" Style="{StaticResource MarkBox}" Margin="12,0,0,0" VerticalAlignment="Center"><TextBlock Style="{StaticResource Mark}"/></Border>
      <StackPanel VerticalAlignment="Center"><TextBlock Text="{Binding [Name]}" FontWeight="SemiBold" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/>
        <Button Style="{StaticResource Soft}" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" Visibility="{Binding [CmdVis]}" HorizontalAlignment="Left" Margin="0,8,0,2" AutomationProperties.HelpText="{Binding [Name]}"/></StackPanel></DockPanel></Border></DataTemplate>

    <!-- home: one card per job, with the color of the page it opens -->
    <DataTemplate x:Key="ServiceBox"><Border Style="{StaticResource Panel}" Margin="0,0,14,14" Padding="16,16,16,14"><DockPanel>
      <DockPanel DockPanel.Dock="Top"><Border x:Name="tile" Style="{StaticResource Tile}" Width="46" Height="46" CornerRadius="13" Background="{DynamicResource pHome}" Margin="0,0,14,0" VerticalAlignment="Top"><TextBlock Style="{StaticResource TileIcon}" FontSize="23" Foreground="#FFFFFF" Text="{Binding [Glyph]}"/></Border>
        <StackPanel VerticalAlignment="Center"><TextBlock Text="{Binding [Name]}" FontSize="16" FontWeight="SemiBold" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [When]}" FontSize="13"/></StackPanel></DockPanel>
      <DockPanel DockPanel.Dock="Bottom" Margin="0,14,0,0" VerticalAlignment="Bottom">
        <Button x:Name="go" DockPanel.Dock="Right" VerticalAlignment="Bottom" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" Padding="13,7" Margin="10,0,0,0" AutomationProperties.HelpText="{Binding [Name]}"/>
        <StackPanel VerticalAlignment="Center"><DockPanel><TextBlock x:Name="mark" Style="{StaticResource Icon}" Text="&#xE73E;" FontSize="14" Foreground="{DynamicResource cGreen}" Margin="0,1,7,0"/><TextBlock x:Name="say" Text="{Binding [Say]}" TextWrapping="Wrap" FontSize="14" FontWeight="SemiBold" Foreground="{DynamicResource cGreen}"/></DockPanel>
          <TextBlock x:Name="say2" Style="{StaticResource Muted}" Text="{Binding [Say2]}" FontSize="13"/></StackPanel></DockPanel><Grid/></DockPanel></Border>
      <DataTemplate.Triggers>
        <DataTrigger Binding="{Binding [Page]}" Value="clean"><Setter TargetName="tile" Property="Background" Value="{DynamicResource pClean}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Page]}" Value="tweaks"><Setter TargetName="tile" Property="Background" Value="{DynamicResource pTweaks}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Page]}" Value="apps"><Setter TargetName="tile" Property="Background" Value="{DynamicResource pApps}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Page]}" Value="repair"><Setter TargetName="tile" Property="Background" Value="{DynamicResource pRepair}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Page]}" Value="windows"><Setter TargetName="tile" Property="Background" Value="{DynamicResource pWindows}"/></DataTrigger>
        <DataTrigger Binding="{Binding [State]}" Value="due"><Setter TargetName="mark" Property="Text" Value="&#xE823;"/><Setter TargetName="mark" Property="Foreground" Value="{DynamicResource cAmber}"/><Setter TargetName="say" Property="Foreground" Value="{DynamicResource cAmber}"/></DataTrigger>
        <MultiDataTrigger><MultiDataTrigger.Conditions><Condition Binding="{Binding [State]}" Value="due"/><Condition Binding="{Binding [Later]}" Value="False"/></MultiDataTrigger.Conditions><Setter TargetName="go" Property="Style" Value="{StaticResource Soft}"/></MultiDataTrigger>
        <DataTrigger Binding="{Binding [State]}" Value="wait"><Setter TargetName="mark" Property="Text" Value="&#xE712;"/><Setter TargetName="mark" Property="Foreground" Value="{DynamicResource cMuted}"/><Setter TargetName="say" Property="Foreground" Value="{DynamicResource cMuted}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Later]}" Value="True"><Setter TargetName="mark" Property="Text" Value="&#xE946;"/><Setter TargetName="mark" Property="Foreground" Value="{DynamicResource cMuted}"/><Setter TargetName="say" Property="Foreground" Value="{DynamicResource cText}"/></DataTrigger>
      </DataTemplate.Triggers></DataTemplate>

    <DataTemplate x:Key="DriveRow"><Border Style="{StaticResource Row}" Padding="18,14,18,15"><DockPanel>
      <Border Style="{StaticResource Tile}" Margin="0,0,14,0"><TextBlock Style="{StaticResource TileIcon}" Text="&#xEDA2;"/></Border>
      <StackPanel><TextBlock Text="{Binding [Name]}" FontWeight="SemiBold" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}"/>
      <ProgressBar Value="{Binding [Pct], Mode=OneWay}" Maximum="100" Margin="0,8,0,0" x:Name="p"/></StackPanel></DockPanel></Border>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [Kind]}" Value="warn"><Setter TargetName="p" Property="Foreground" Value="{DynamicResource cAmber}"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- apps: one card each. A click anywhere on it ticks it (Tag "card"). A ticked one gets the color of the page. -->
    <Style x:Key="AppCard" TargetType="Border" BasedOn="{StaticResource Panel}"><Setter Property="Tag" Value="card"/><Setter Property="Cursor" Value="Hand"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="BorderBrush" Value="{DynamicResource cEdge}"/></Trigger>
        <DataTrigger Binding="{Binding [Sel]}" Value="True"><Setter Property="BorderBrush" Value="{DynamicResource cCyan}"/></DataTrigger></Style.Triggers></Style>
    <DataTemplate x:Key="AppRow"><Border x:Name="card" Style="{StaticResource AppCard}" Margin="0,0,10,10" Padding="13,12,12,10"><Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="50"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <Grid Grid.RowSpan="3" Width="38" Height="38" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="0,2,0,0"><Border CornerRadius="11" Background="{DynamicResource cTint}" Visibility="{Binding [LetterVis]}"><TextBlock Text="{Binding [Letter]}" FontFamily="{StaticResource Head}" FontSize="18" FontWeight="SemiBold" Foreground="{DynamicResource cCyan}" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <Image Source="{Binding [Icon]}" RenderOptions.BitmapScalingMode="HighQuality"/></Grid>
      <WrapPanel Grid.Column="1"><TextBlock Text="{Binding [Name]}" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,0,8,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" FontSize="12.5" Text="{Binding [Badge]}"/></Border></WrapPanel>
      <CheckBox x:Name="box" Grid.Column="2" IsChecked="{Binding [Sel], Mode=TwoWay}" Tag="app:pick" Margin="8,0,-10,0" VerticalAlignment="Top" AutomationProperties.Name="{Binding [Name]}"/>
      <TextBlock Grid.Row="1" Grid.Column="1" Grid.ColumnSpan="2" Style="{StaticResource Muted}" FontSize="13" Text="{Binding [Text]}" Margin="0,1,-4,0"/>
      <WrapPanel Grid.Row="2" Grid.Column="1" Grid.ColumnSpan="2" Margin="0,8,0,0">
        <Button Style="{StaticResource Soft}" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" Visibility="{Binding [CmdVis]}" Margin="0,0,4,0" MinWidth="70" FontSize="13.5" Padding="11,4,11,5" AutomationProperties.HelpText="{Binding [Name]}"/>
        <Button x:Name="web" Style="{StaticResource Quiet}" Tag="app:web" Content="Website" Visibility="{Binding [WebVis]}" FontSize="13.5" Padding="8,4,8,5" ToolTip="{Binding [Url]}" AutomationProperties.HelpText="{Binding [Name]}"/>
        <Button Style="{StaticResource Quiet}" Tag="app:remove" Content="Uninstall" Visibility="{Binding [RemoveVis]}" FontSize="13.5" Padding="8,4,8,5" AutomationProperties.HelpText="{Binding [Name]}"/></WrapPanel></Grid></Border>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [CmdVis]}" Value="Collapsed"><Setter TargetName="web" Property="Margin" Value="-8,0,0,0"/></DataTrigger>
        <Trigger SourceName="card" Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="{DynamicResource cCyan}"/></Trigger></DataTemplate.Triggers></DataTemplate>

    <!-- a row with a switch and details -->
    <DataTemplate x:Key="SwitchRow"><Border Style="{StaticResource Row}"><StackPanel><DockPanel>
      <ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource Pic}" Visibility="{Binding [PicVis]}" Margin="0,0,14,0" VerticalAlignment="Center"/>
      <CheckBox DockPanel.Dock="Right" Style="{StaticResource Switch}" IsChecked="{Binding [On], Mode=TwoWay}" IsEnabled="{Binding [Can]}" Tag="{Binding [Cmd]}" Margin="14,0,0,0" AutomationProperties.Name="{Binding [Name]}"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="row:more" Content="{Binding [MoreText]}" Visibility="{Binding [MoreBtn]}" Margin="10,-3,0,-3" AutomationProperties.HelpText="{Binding [Name]}"/>
      <StackPanel VerticalAlignment="Center"><WrapPanel><TextBlock Text="{Binding [Name]}" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,0,10,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" Text="{Binding [Badge]}"/></Border></WrapPanel>
        <TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/></StackPanel></DockPanel>
      <Border x:Name="more" Visibility="{Binding [MoreVis]}" Margin="0,12,0,4" Padding="16,13" CornerRadius="10" Background="{DynamicResource cBg}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="112"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <TextBlock Style="{StaticResource Muted}" Text="What it does"/><TextBlock Grid.Column="1" Text="{Binding [Does]}" FontSize="14" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="1" Style="{StaticResource Muted}" Text="You notice" Margin="0,8,0,0"/><TextBlock Grid.Row="1" Grid.Column="1" Text="{Binding [Notice]}" FontSize="14" Margin="0,8,0,0" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="2" Style="{StaticResource Muted}" Text="Downside" Margin="0,8,0,0"/><TextBlock Grid.Row="2" Grid.Column="1" Text="{Binding [Down]}" FontSize="14" Margin="0,8,0,0" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="3" Style="{StaticResource Muted}" Text="It changes" Margin="0,8,0,0"/><TextBlock Grid.Row="3" Grid.Column="1" Text="{Binding [Where]}" Margin="0,9,0,0" FontSize="13" Foreground="{DynamicResource cMuted}" TextWrapping="Wrap"/></Grid></Border>
      </StackPanel></Border></DataTemplate>

    <!-- a row with a tick box and a size. A click anywhere on it ticks it (Tag "card"). -->
    <DataTemplate x:Key="PickRow"><Border x:Name="card" Style="{StaticResource Row}" Tag="card" Cursor="Hand" Padding="18,10"><DockPanel>
      <CheckBox x:Name="box" IsChecked="{Binding [Sel], Mode=TwoWay}" IsEnabled="{Binding [Can]}" Tag="{Binding [Cmd]}" Margin="0,0,6,0" AutomationProperties.Name="{Binding [Name]}"/>
      <ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource Pic}" Visibility="{Binding [PicVis]}" Margin="0,0,14,0" VerticalAlignment="Center"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Soft}" Tag="{Binding [Cmd2]}" Content="{Binding [Cmd2Text]}" Visibility="{Binding [Cmd2Vis]}" Margin="14,0,0,0" AutomationProperties.HelpText="{Binding [Name]}"/>
      <TextBlock DockPanel.Dock="Right" Text="{Binding [Size]}" FontFamily="{StaticResource Head}" FontSize="16" FontWeight="SemiBold" VerticalAlignment="Center" Margin="14,0,0,0" TextWrapping="NoWrap"/>
      <StackPanel VerticalAlignment="Center"><WrapPanel><TextBlock Text="{Binding [Name]}" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,0,10,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" Text="{Binding [Badge]}"/></Border></WrapPanel>
        <TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/></StackPanel></DockPanel></Border>
      <DataTemplate.Triggers><Trigger SourceName="card" Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="{DynamicResource cCyan}"/></Trigger>
        <DataTrigger Binding="{Binding [Can]}" Value="False"><Setter TargetName="card" Property="Cursor" Value="Arrow"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- a row with a button -->
    <DataTemplate x:Key="ActRow"><Border Style="{StaticResource Row}"><DockPanel>
      <ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource Pic}" Visibility="{Binding [PicVis]}" Margin="0,0,14,0" VerticalAlignment="Center"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Soft}" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" IsEnabled="{Binding [Can]}" Visibility="{Binding [CmdVis]}" Margin="16,0,0,0" MinWidth="86" AutomationProperties.HelpText="{Binding [Name]}"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="{Binding [Cmd2]}" Content="{Binding [Cmd2Text]}" Visibility="{Binding [Cmd2Vis]}" Margin="16,0,-8,0" AutomationProperties.HelpText="{Binding [Name]}"/>
      <StackPanel VerticalAlignment="Center"><WrapPanel><TextBlock Text="{Binding [Name]}" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,0,10,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" Text="{Binding [Badge]}"/></Border></WrapPanel>
        <TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}" MaxWidth="660" HorizontalAlignment="Left"/></StackPanel></DockPanel></Border></DataTemplate>

    <!-- what uses the PC right now -->
    <DataTemplate x:Key="SlowRow"><Border Style="{StaticResource Row}" Padding="18,9"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="90"/><ColumnDefinition Width="100"/><ColumnDefinition Width="110"/><ColumnDefinition Width="96"/></Grid.ColumnDefinitions>
      <TextBlock Text="{Binding [Name]}" ToolTip="{Binding [Name]}" VerticalAlignment="Center" FontWeight="SemiBold" TextWrapping="NoWrap" TextTrimming="CharacterEllipsis"/>
      <TextBlock Grid.Column="1" Text="{Binding [Cpu]}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
      <TextBlock Grid.Column="2" Text="{Binding [Ram]}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
      <TextBlock Grid.Column="3" Text="{Binding [Gpu]}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
      <Button Grid.Column="4" Style="{StaticResource Soft}" Content="Close" Tag="slow:close" Visibility="{Binding [CmdVis]}" HorizontalAlignment="Right" Padding="13,5" AutomationProperties.HelpText="{Binding [Name]}"/></Grid></Border></DataTemplate>

    <DataTemplate x:Key="GuideRow"><StackPanel>
      <Border x:Name="set" Style="{StaticResource Row}" Padding="18,10" Visibility="Collapsed"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="280"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <TextBlock Text="{Binding [Name]}" TextWrapping="Wrap" Margin="0,0,12,0"/><TextBlock Grid.Column="1" Text="{Binding [Text]}" FontWeight="SemiBold" TextWrapping="Wrap"/></Grid></Border>
      <TextBlock x:Name="line" Text="{Binding [Text]}" TextWrapping="Wrap" Margin="18,16,18,6" FontWeight="SemiBold" Visibility="Collapsed"/>
      <TextBlock x:Name="note" Style="{StaticResource Muted}" Text="{Binding [Text]}" Margin="18,4,18,10" Visibility="Collapsed" MaxWidth="680" HorizontalAlignment="Left"/></StackPanel>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [Kind]}" Value="set"><Setter TargetName="set" Property="Visibility" Value="Visible"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="line"><Setter TargetName="line" Property="Visibility" Value="Visible"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="note"><Setter TargetName="note" Property="Visibility" Value="Visible"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- groups: an icon and a heading, then its rows in one card. A long group comes in pieces: Corner,
         Edge and Gap make them look like one card. -->
    <DataTemplate x:Key="GroupHead"><DockPanel Margin="0,0,0,10"><TextBlock Style="{StaticResource GroupIcon}" Text="{Binding [Glyph]}" Visibility="{Binding [PicVis]}"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="pick:all" Content="{Binding [AllText]}" Visibility="{Binding [AllVis]}" VerticalAlignment="Bottom" Padding="9,3" Margin="14,-6,0,-6" AutomationProperties.HelpText="{Binding [Name]}"/>
      <StackPanel><TextBlock Style="{StaticResource H2}" Text="{Binding [Name]}"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/></StackPanel></DockPanel></DataTemplate>
    <DataTemplate x:Key="GroupSwitch"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}"/>
      <Border Style="{StaticResource Panel}" CornerRadius="{Binding [Corner]}" BorderThickness="{Binding [Edge]}"><ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource SwitchRow}"/></Border></StackPanel></DataTemplate>
    <DataTemplate x:Key="GroupPick"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}"/>
      <Border Style="{StaticResource Panel}" CornerRadius="{Binding [Corner]}" BorderThickness="{Binding [Edge]}"><ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource PickRow}"/></Border></StackPanel></DataTemplate>
    <DataTemplate x:Key="GroupAct"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}"/>
      <Border Style="{StaticResource Panel}" CornerRadius="{Binding [Corner]}" BorderThickness="{Binding [Edge]}"><ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource ActRow}"/></Border></StackPanel></DataTemplate>
    <!-- one line of app cards, the first one of a group with its heading -->
    <DataTemplate x:Key="GroupApp"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}" Margin="0,0,12,0"/>
      <ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource AppRow}"><ItemsControl.ItemsPanel><ItemsPanelTemplate><UniformGrid Rows="1" Columns="{DynamicResource nApps}"/></ItemsPanelTemplate></ItemsControl.ItemsPanel></ItemsControl></StackPanel></DataTemplate>
  </Window.Resources>

  <Grid x:Name="Root"><Grid.ColumnDefinitions><ColumnDefinition Width="224"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <!-- sidebar -->
    <Border Background="{DynamicResource cSide}"><DockPanel>
      <Canvas x:Name="Logo" DockPanel.Dock="Top" Width="164" Height="20" Margin="20,24,0,4" HorizontalAlignment="Left"/>
      <TextBlock DockPanel.Dock="Top" Style="{StaticResource Muted}" Text="made by Temp" Margin="20,4,0,12" FontSize="13"/>
      <StackPanel DockPanel.Dock="Bottom" Margin="0,4,0,12">
        <Border x:Name="UpdateBox" Visibility="Collapsed" Margin="12,0,12,6" Padding="12,7,8,7" CornerRadius="12" Background="{DynamicResource cPanel}"><DockPanel>
          <Button x:Name="UpdateBtn" DockPanel.Dock="Right" Style="{StaticResource Soft}" Tag="about:update" Content="Get it" Padding="12,6" Margin="8,0,0,0"/><TextBlock x:Name="UpdateText" FontSize="13" VerticalAlignment="Center"/></DockPanel></Border>
        <Border Margin="12,0,12,8" Padding="3" CornerRadius="11" Background="{DynamicResource cHover}"><UniformGrid Rows="1">
          <RadioButton x:Name="ThemeLight" Style="{StaticResource Half}" Uid="&#xE706;" Tag="theme:light" Content="Light" IsChecked="True" AutomationProperties.Name="Light mode"/>
          <RadioButton x:Name="ThemeDark" Style="{StaticResource Half}" Uid="&#xE708;" Tag="theme:dark" Content="Dark" AutomationProperties.Name="Dark mode"/></UniformGrid></Border>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pAbout}" Uid="&#xE946;" Tag="go:about" Content="About and settings"/></StackPanel>
      <ScrollViewer Style="{StaticResource Page}"><StackPanel>
        <RadioButton x:Name="NavHome" Style="{StaticResource Nav}" Background="{DynamicResource pHome}" Uid="&#xE80F;" Tag="go:home" Content="Home" IsChecked="True"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pApps}" Uid="&#xE71D;" Tag="go:apps" Content="Apps"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pTweaks}" Uid="&#xE9F5;" Tag="go:tweaks" Content="Tweaks"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pClean}" Uid="&#xEA99;" Tag="go:clean" Content="Clean up"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pStartup}" Uid="&#xE7E8;" Tag="go:startup" Content="Startup apps"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pBloat}" Uid="&#xE74D;" Tag="go:bloat" Content="Bloatware"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pGames}" Uid="&#xE7FC;" Tag="go:games" Content="Games"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pNet}" Uid="&#xE774;" Tag="go:net" Content="Internet"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pRepair}" Uid="&#xE90F;" Tag="go:repair" Content="Repair"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pWindows}" Uid="&#xE7F4;" Tag="go:windows" Content="Windows"/>
      </StackPanel></ScrollViewer></DockPanel></Border>

    <Grid Grid.Column="1"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <StackPanel Grid.RowSpan="3" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Panel.ZIndex="5">
        <Button Style="{StaticResource Cap}" Tag="win:min" Content="&#xE921;" AutomationProperties.Name="Minimize"/>
        <Button x:Name="MaxBtn" Style="{StaticResource Cap}" Tag="win:max" Content="&#xE922;" AutomationProperties.Name="Maximize"/>
        <Button Style="{StaticResource Cap}" Tag="win:close" Content="&#xE8BB;" AutomationProperties.Name="Close"/></StackPanel>
      <Border x:Name="LookBar" Visibility="Collapsed" Background="{DynamicResource cAmberSoft}" Padding="34,9,150,9"><DockPanel>
        <Button DockPanel.Dock="Right" Tag="app:elevate" Content="Restart as admin" shell:WindowChrome.IsHitTestVisibleInChrome="True"/>
        <TextBlock Text="Look-only mode: RigCare was not given admin rights, so it can check things but not change them." VerticalAlignment="Center" FontSize="14" Margin="0,0,14,0"/></DockPanel></Border>

      <Grid x:Name="Pages" Grid.Row="1" Margin="34,40,22,0">
        <!-- home -->
        <DockPanel x:Name="P_home">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,20"><Border Style="{StaticResource HeadTile}"><TextBlock Style="{StaticResource HeadIcon}" Text="&#xE80F;"/></Border>
            <Button x:Name="QuickBtn" DockPanel.Dock="Right" Style="{StaticResource Primary}" Uid="&#xE945;" Tag="quick:plan" Content="Quick Boost" FontSize="16" Padding="23,13" Margin="16,8,0,0" VerticalAlignment="Center" ToolTip="Cleans up, clears old shaders and switches on the recommended tweaks. It shows the list first."/>
            <StackPanel VerticalAlignment="Center"><TextBlock x:Name="HomeTitle" Style="{StaticResource H1}" Text="Checking this PC"/><TextBlock x:Name="HomeSay" Style="{StaticResource Lead}" Foreground="{DynamicResource cText}"/><TextBlock x:Name="HomePc" Style="{StaticResource Lead}" FontSize="14" Text="Looking at this PC"/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,24">
            <ItemsControl x:Name="HomeBoxes" Focusable="False" Margin="0,0,-14,0" ItemTemplate="{StaticResource ServiceBox}"><ItemsControl.ItemsPanel><ItemsPanelTemplate><UniformGrid Columns="{DynamicResource nJobs}"/></ItemsPanelTemplate></ItemsControl.ItemsPanel></ItemsControl>
            <Grid Margin="0,12,0,0"><Grid.ColumnDefinitions><ColumnDefinition Width="3*"/><ColumnDefinition Width="14"/><ColumnDefinition Width="2*"/></Grid.ColumnDefinitions>
              <StackPanel><DockPanel Margin="0,0,0,10"><Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="home:report" Content="Save as a report" Margin="0,-8,0,-6"/><TextBlock Style="{StaticResource H2}" Text="PC check"/></DockPanel>
                <Border Style="{StaticResource Panel}"><Grid><TextBlock x:Name="CheckWait" Style="{StaticResource Muted}" Text="Checking RAM, screen, drivers and drives" Margin="18,15"/><ItemsControl x:Name="HomeChecks" Focusable="False" ItemTemplate="{StaticResource CheckRow}"/></Grid></Border></StackPanel>
              <StackPanel Grid.Column="2"><TextBlock Style="{StaticResource H2}" Text="Drives" Margin="0,0,0,10"/>
                <Border Style="{StaticResource Panel}"><ItemsControl x:Name="HomeDrives" Focusable="False" ItemTemplate="{StaticResource DriveRow}"/></Border>
                <TextBlock x:Name="HomeFreed" Style="{StaticResource Muted}" Margin="2,12,0,0"/></StackPanel></Grid>
          </StackPanel></ScrollViewer></DockPanel>

        <!-- apps -->
        <DockPanel x:Name="P_apps" Visibility="Collapsed">
          <StackPanel DockPanel.Dock="Top" Margin="0,0,12,10"><DockPanel><Border Style="{StaticResource HeadTile}"><TextBlock Style="{StaticResource HeadIcon}" Text="&#xE71D;"/></Border>
              <StackPanel DockPanel.Dock="Right" Width="224" Margin="18,2,0,0"><TextBox x:Name="AppSearch" Uid="Search apps" AutomationProperties.Name="Search apps"/><WrapPanel x:Name="AppLists" HorizontalAlignment="Right" Margin="0,4,0,-4"/></StackPanel>
              <StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H1}" Text="Apps"/><TextBlock Style="{StaticResource Lead}" Text="Click what you want and install it all in one go. Every app comes from its own maker through winget, which checks the file before it runs."/></StackPanel></DockPanel>
            <WrapPanel x:Name="AppCats" Margin="0,16,-6,0"/></StackPanel>
          <Border DockPanel.Dock="Bottom" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="0,12" Margin="0,0,12,0"><DockPanel>
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" Margin="10,0,0,0"><Button Style="{StaticResource Quiet}" Tag="apps:none" Content="Clear" x:Name="AppsClear"/>
              <Button x:Name="AppsGo" Style="{StaticResource Primary}" Uid="&#xE896;" Tag="apps:install" Content="Install" IsEnabled="False" Margin="8,0,0,0"/></StackPanel>
            <WrapPanel x:Name="AppSets" VerticalAlignment="Center"><TextBlock Style="{StaticResource Muted}" Text="Start from a set:" VerticalAlignment="Center" Margin="0,0,4,0"/></WrapPanel></DockPanel></Border>
          <DockPanel DockPanel.Dock="Top" Margin="0,2,12,0"><Button x:Name="AppAll" DockPanel.Dock="Right" Uid="&#xE73E;" Style="{StaticResource IconBtn}" Tag="apps:all" VerticalAlignment="Top" Margin="14,0,0,12" Padding="13,6" Visibility="Collapsed"/>
            <TextBlock x:Name="AppNote" Style="{StaticResource Muted}" VerticalAlignment="Center" Margin="0,0,0,12" Visibility="Collapsed"/></DockPanel>
          <ItemsControl x:Name="AppGroups" Style="{StaticResource Long}" ItemTemplate="{StaticResource GroupApp}"/></DockPanel>

        <!-- tweaks -->
        <DockPanel x:Name="P_tweaks" Visibility="Collapsed">
          <StackPanel DockPanel.Dock="Top" Margin="0,0,12,12"><DockPanel><Border Style="{StaticResource HeadTile}"><TextBlock Style="{StaticResource HeadIcon}" Text="&#xE9F5;"/></Border>
              <TextBox x:Name="TweakSearch" DockPanel.Dock="Right" Width="224" VerticalAlignment="Top" Margin="18,2,0,0" Uid="Search tweaks" AutomationProperties.Name="Search tweaks"/>
              <StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H1}" Text="Tweaks"/><TextBlock Style="{StaticResource Lead}" Text="Each switch shows how this PC is set right now. Your old setting is saved before anything changes, so switching off puts it back."/></StackPanel></DockPanel>
            <DockPanel Margin="0,16,0,0"><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button x:Name="TweakUndo" Style="{StaticResource Quiet}" Tag="tweak:undoall" Content="Put everything back"/>
                <Button x:Name="TweakRec" Style="{StaticResource Primary}" Uid="&#xE73E;" Tag="tweak:rec" Content="Switch on the recommended ones" Margin="8,0,0,0"/></StackPanel><WrapPanel x:Name="TweakCats" VerticalAlignment="Center" Margin="0,6,0,0"/></DockPanel></StackPanel>
          <TextBlock x:Name="TweakNote" DockPanel.Dock="Top" Style="{StaticResource Muted}" Text="Reading this PC's settings" Margin="0,4,12,14"/><ItemsControl x:Name="TweakGroups" Style="{StaticResource Long}" ItemTemplate="{StaticResource GroupSwitch}"/></DockPanel>

        <!-- clean -->
        <DockPanel x:Name="P_clean" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18"><Border Style="{StaticResource HeadTile}"><TextBlock Style="{StaticResource HeadIcon}" Text="&#xEA99;"/></Border>
            <Button DockPanel.Dock="Right" Style="{StaticResource IconBtn}" Uid="&#xE72C;" Tag="clean:scan" Content="Scan again" VerticalAlignment="Center" Margin="18,10,0,0"/>
            <StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H1}" Text="Clean up"/><TextBlock Style="{StaticResource Lead}" Text="Temp files, caches and leftovers. Your own files, passwords, logins, history and game saves are never on this list."/></StackPanel></DockPanel>
          <Border DockPanel.Dock="Bottom" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="0,12" Margin="0,0,12,0"><DockPanel><Button x:Name="CleanGo" DockPanel.Dock="Right" Style="{StaticResource Primary}" Uid="&#xEA99;" Tag="clean:go" Content="Clean" IsEnabled="False"/><Button x:Name="CleanLast" DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="clean:last" Content="What the last cleanup deleted" Visibility="Collapsed" Margin="0,0,8,0"/>
            <TextBlock x:Name="CleanSum" Style="{StaticResource Muted}" VerticalAlignment="Center"/></DockPanel></Border>
          <TextBlock x:Name="CleanNote" DockPanel.Dock="Top" Style="{StaticResource Muted}" Margin="0,0,12,14"/><ItemsControl x:Name="CleanGroups" Style="{StaticResource Long}" ItemTemplate="{StaticResource GroupPick}"/></DockPanel>

        <!-- startup -->
        <DockPanel x:Name="P_startup" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18"><Border Style="{StaticResource HeadTile}"><TextBlock Style="{StaticResource HeadIcon}" Text="&#xE7E8;"/></Border>
            <Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="open:ms-settings:startupapps" Content="Open in Windows Settings" VerticalAlignment="Center" Margin="18,10,0,0"/>
            <StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H1}" Text="Startup apps"/><TextBlock Style="{StaticResource Lead}" Text="Fewer apps here means a faster start and more free RAM. An app you switch off stays installed and opens when you click it."/></StackPanel></DockPanel>
          <TextBlock x:Name="StartNote" DockPanel.Dock="Top" Style="{StaticResource Muted}" Text="Reading the list" Margin="0,0,12,14"/><ItemsControl x:Name="StartGroups" Style="{StaticResource Long}" ItemTemplate="{StaticResource GroupSwitch}"/></DockPanel>

        <!-- bloatware -->
        <DockPanel x:Name="P_bloat" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18"><Border Style="{StaticResource HeadTile}"><TextBlock Style="{StaticResource HeadIcon}" Text="&#xE74D;"/></Border>
            <StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H1}" Text="Bloatware"/><TextBlock Style="{StaticResource Lead}" Text="Apps that came with Windows or the PC. They are removed for your account only, and most can be put back from the list below."/></StackPanel></DockPanel>
          <Border DockPanel.Dock="Bottom" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="0,12" Margin="0,0,12,0"><DockPanel><Button x:Name="BloatGo" DockPanel.Dock="Right" Style="{StaticResource Primary}" Uid="&#xE74D;" Tag="bloat:remove" Content="Remove" IsEnabled="False" Margin="14,0,0,0"/>
            <TextBlock Style="{StaticResource Muted}" VerticalAlignment="Center" Text="The Store, Xbox apps, Photos, Calculator and other apps Windows or games need are never listed."/></DockPanel></Border>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16"><TextBlock x:Name="BloatNote" Style="{StaticResource Muted}" Text="Looking for preinstalled apps" Margin="0,0,0,14"/><ItemsControl x:Name="BloatGroups" Focusable="False" ItemTemplate="{StaticResource GroupPick}"/><ItemsControl x:Name="BloatBack" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/></StackPanel></ScrollViewer></DockPanel>

        <!-- games -->
        <DockPanel x:Name="P_games" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18"><Border Style="{StaticResource HeadTile}"><TextBlock Style="{StaticResource HeadIcon}" Text="&#xE7FC;"/></Border>
            <StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H1}" Text="Games"/><TextBlock Style="{StaticResource Lead}" Text="For when a game stutters, will not start, or could look and run better."/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16">
            <Border Style="{StaticResource Panel}"><StackPanel>
              <DockPanel Margin="18,16"><Border DockPanel.Dock="Left" Style="{StaticResource Tile}" Margin="0,0,14,0"><TextBlock Style="{StaticResource TileIcon}" Text="&#xEC4A;"/></Border>
                <Button x:Name="SlowBtn" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="slow:scan" Content="Measure" Margin="18,0,0,0"/><StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H2}" Text="What is slowing this PC down right now"/><TextBlock x:Name="SlowNote" Style="{StaticResource Muted}" Text="Measures every app for two seconds. Do it while the game is running."/></StackPanel></DockPanel>
              <Border x:Name="SlowPanel" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Visibility="Collapsed"><StackPanel>
                <Border Style="{StaticResource Row}" Padding="18,8"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="90"/><ColumnDefinition Width="100"/><ColumnDefinition Width="110"/><ColumnDefinition Width="96"/></Grid.ColumnDefinitions>
                  <TextBlock Style="{StaticResource Muted}" Text="App"/><TextBlock Grid.Column="1" Style="{StaticResource Muted}" Text="CPU" HorizontalAlignment="Right"/><TextBlock Grid.Column="2" Style="{StaticResource Muted}" Text="RAM" HorizontalAlignment="Right"/><TextBlock Grid.Column="3" Style="{StaticResource Muted}" Text="Graphics card" HorizontalAlignment="Right"/></Grid></Border>
                <ItemsControl x:Name="SlowRows" Focusable="False" ItemTemplate="{StaticResource SlowRow}"/></StackPanel></Border></StackPanel></Border>
            <DockPanel Margin="0,26,0,12"><Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="files:scan" Content="Check again" VerticalAlignment="Center"/><Button x:Name="FilesFix" DockPanel.Dock="Right" Style="{StaticResource Primary}" Uid="&#xE896;" Tag="files:fix" Content="Install what is missing" Visibility="Collapsed" Margin="0,0,6,0"/><StackPanel><TextBlock Style="{StaticResource H2}" Text="Files that games need"/><TextBlock x:Name="FilesNote" Style="{StaticResource Muted}" Text="Checking Visual C++ and DirectX"/></StackPanel></DockPanel>
            <ItemsControl x:Name="FilesRows" Focusable="False" Margin="0,0,-12,0" ItemTemplate="{StaticResource FileRow}"><ItemsControl.ItemsPanel><ItemsPanelTemplate><UniformGrid Columns="{DynamicResource nCols}"/></ItemsPanelTemplate></ItemsControl.ItemsPanel></ItemsControl>
            <DockPanel Margin="0,14,0,0"><Button x:Name="GuideOpen" DockPanel.Dock="Right" Tag="guide:open" Content="Open the driver app" Visibility="Collapsed"/><StackPanel><TextBlock Style="{StaticResource H2}" Text="Graphics card guide"/><TextBlock Style="{StaticResource Muted}" Text="What to pick in your card's own app. Nothing is changed from here."/></StackPanel></DockPanel>
            <WrapPanel x:Name="GuideTabs" Margin="0,12,0,6"/>
            <Border Style="{StaticResource Panel}" Padding="0,0,0,6"><ItemsControl x:Name="GuideRows" Focusable="False" ItemTemplate="{StaticResource GuideRow}"/></Border>
          </StackPanel></ScrollViewer></DockPanel>

        <!-- internet -->
        <DockPanel x:Name="P_net" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18"><Border Style="{StaticResource HeadTile}"><TextBlock Style="{StaticResource HeadIcon}" Text="&#xE774;"/></Border>
            <StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H1}" Text="Internet"/><TextBlock Style="{StaticResource Lead}" Text="Find out if lag comes from your Wi-Fi, your router or your provider, and pick a faster DNS."/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16">
            <Border Style="{StaticResource Panel}"><StackPanel>
              <DockPanel Margin="18,16"><Border DockPanel.Dock="Left" Style="{StaticResource Tile}" Margin="0,0,14,0"><TextBlock Style="{StaticResource TileIcon}" Text="&#xEC4A;"/></Border>
                <Button x:Name="NetBtn" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="net:test" Content="Test my connection" Margin="18,0,0,0"/><StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H2}" Text="Connection test"/><TextBlock x:Name="NetNote" Style="{StaticResource Muted}" Text="Takes about 10 seconds. It sends small pings to your router and to the internet."/></StackPanel></DockPanel>
              <Border x:Name="NetPanel" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Visibility="Collapsed"><StackPanel><UniformGrid x:Name="NetNums" Rows="1"/><Border BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0"><ItemsControl x:Name="NetRows" Focusable="False" ItemTemplate="{StaticResource CheckRow}"/></Border></StackPanel></Border></StackPanel></Border>
            <DockPanel Margin="0,26,0,12"><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button Style="{StaticResource Quiet}" Tag="dns:flush" Content="Flush DNS"/><Button Tag="dns:speed" Content="Test the speed of each" Margin="6,0,0,0"/></StackPanel>
              <StackPanel><TextBlock Style="{StaticResource H2}" Text="DNS"/><TextBlock x:Name="DnsNote" Style="{StaticResource Muted}" Text="Reading your DNS"/></StackPanel></DockPanel>
            <Border Style="{StaticResource Panel}"><ItemsControl x:Name="DnsRows" Focusable="False" ItemTemplate="{StaticResource ActRow}"/></Border>
            <TextBlock Style="{StaticResource Muted}" Margin="2,12,0,0" MaxWidth="680" HorizontalAlignment="Left" Text="A faster DNS opens websites and game launchers a bit quicker. It does not lower ping inside a game. If names stop working after a switch, RigCare puts your old DNS back by itself."/>
          </StackPanel></ScrollViewer></DockPanel>

        <!-- repair -->
        <DockPanel x:Name="P_repair" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18"><Border Style="{StaticResource HeadTile}"><TextBlock Style="{StaticResource HeadIcon}" Text="&#xE90F;"/></Border>
            <StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H1}" Text="Repair"/><TextBlock Style="{StaticResource Lead}" Text="Fixes for common Windows problems. Each one says what it does and what it resets before it starts."/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16">
            <Border Style="{StaticResource Panel}" Padding="18,16" Margin="0,0,0,26"><DockPanel><Border DockPanel.Dock="Left" Style="{StaticResource Tile}" VerticalAlignment="Top" Margin="0,2,14,0"><TextBlock Style="{StaticResource TileIcon}" Text="&#xE95E;"/></Border>
              <Button DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="health:ask" Content="Start the scan" Margin="20,0,0,0"/>
              <StackPanel><TextBlock Style="{StaticResource H2}" Text="Windows health scan"/><TextBlock Style="{StaticResource Muted}" MaxWidth="600" HorizontalAlignment="Left" Margin="0,2,0,0" Text="Checks every Windows file with Windows' own tool (sfc /scannow) and replaces damaged ones. DISM only runs when it is needed. Takes 5 to 15 minutes, and you can keep using the PC."/>
                <TextBlock x:Name="HealthLast" Style="{StaticResource Muted}" Margin="0,6,0,0"/></StackPanel></DockPanel></Border>
            <ItemsControl x:Name="RepairGroups" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/></StackPanel></ScrollViewer></DockPanel>

        <!-- windows -->
        <DockPanel x:Name="P_windows" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18"><Border Style="{StaticResource HeadTile}"><TextBlock Style="{StaticResource HeadIcon}" Text="&#xE7F4;"/></Border>
            <StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H1}" Text="Windows"/><TextBlock Style="{StaticResource Lead}" Text="How updates arrive, extra Windows features, and shortcuts to the classic settings windows."/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16"><ItemsControl x:Name="UpdGroups" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/><ItemsControl x:Name="FeatGroups" Focusable="False" ItemTemplate="{StaticResource GroupSwitch}"/>
            <TextBlock Style="{StaticResource H2}" Text="Classic settings windows"/><WrapPanel x:Name="PanelBtns" Margin="0,12,-8,0"/></StackPanel></ScrollViewer></DockPanel>

        <!-- about -->
        <DockPanel x:Name="P_about" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18"><Border Style="{StaticResource HeadTile}"><TextBlock Style="{StaticResource HeadIcon}" Text="&#xE946;"/></Border>
            <StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H1}" Text="About and settings"/><TextBlock x:Name="AboutVer" Style="{StaticResource Lead}"/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16"><ItemsControl x:Name="AboutGroups" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/></StackPanel></ScrollViewer></DockPanel>
      </Grid>

      <!-- the job that is running -->
      <Border x:Name="JobBar" Grid.Row="2" Visibility="Collapsed" Background="{DynamicResource cPanel}" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="34,13,34,15"><StackPanel>
        <DockPanel><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button x:Name="JobList" Style="{StaticResource Quiet}" Tag="job:list" Content="Open as a text file" Visibility="Collapsed"/><Button x:Name="JobMore" Style="{StaticResource Quiet}" Tag="job:more" Content="Show details"/><Button x:Name="JobStop" Tag="job:stop" Content="Stop" Margin="6,0,0,0"/></StackPanel>
          <StackPanel VerticalAlignment="Center" Margin="0,0,20,0"><DockPanel><TextBlock x:Name="JobPct" DockPanel.Dock="Right" FontFamily="{StaticResource Head}" FontWeight="SemiBold"/><TextBlock x:Name="JobText" FontWeight="SemiBold" TextWrapping="NoWrap" TextTrimming="CharacterEllipsis"/></DockPanel><ProgressBar x:Name="JobProg" Maximum="100" Margin="0,8,0,0"/></StackPanel></DockPanel>
        <ListBox x:Name="JobLog" Visibility="Collapsed" Height="150" Margin="0,12,0,0" SelectionMode="Extended" FontFamily="Cascadia Mono, Consolas" FontSize="13" Foreground="{DynamicResource cText}" Background="{DynamicResource cBg}" BorderBrush="{DynamicResource cLine}" AutomationProperties.Name="Details" ScrollViewer.HorizontalScrollBarVisibility="Disabled" VirtualizingPanel.IsVirtualizing="True" VirtualizingPanel.VirtualizationMode="Recycling" VirtualizingPanel.ScrollUnit="Item">
          <ListBox.Template><ControlTemplate TargetType="ListBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="10"><ScrollViewer x:Name="Scroll" Focusable="False" CanContentScroll="True" Padding="10,8"><ItemsPresenter/></ScrollViewer></Border></ControlTemplate></ListBox.Template>
          <ListBox.ItemTemplate><DataTemplate><TextBlock Text="{Binding Mode=OneTime}" TextWrapping="Wrap" LineHeight="19"/></DataTemplate></ListBox.ItemTemplate>
          <ListBox.ItemContainerStyle><Style TargetType="ListBoxItem"><Setter Property="FocusVisualStyle" Value="{x:Null}"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><Border x:Name="B" Background="Transparent" Padding="4,0"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsSelected" Value="True"><Setter TargetName="B" Property="Background" Value="{DynamicResource cHover}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style></ListBox.ItemContainerStyle></ListBox></StackPanel></Border>

      <!-- short message -->
      <Border x:Name="Toast" Grid.Row="1" Visibility="Collapsed" HorizontalAlignment="Center" VerticalAlignment="Bottom" Margin="36,0,36,100" Cursor="Hand" ToolTip="Click to hide" Padding="18,12" CornerRadius="12" Background="{DynamicResource cText}" MaxWidth="640"><TextBlock x:Name="ToastText" Foreground="{DynamicResource cBg}"/></Border>
    </Grid>

    <!-- question -->
    <Grid x:Name="Ask" Grid.ColumnSpan="2" Visibility="Collapsed" Background="{DynamicResource cShade}" Panel.ZIndex="20" FocusManager.IsFocusScope="True" KeyboardNavigation.TabNavigation="Cycle" KeyboardNavigation.DirectionalNavigation="Contained" KeyboardNavigation.ControlTabNavigation="Cycle">
      <Border x:Name="AskBox" Focusable="True" KeyboardNavigation.IsTabStop="False" FocusVisualStyle="{x:Null}" Style="{StaticResource Panel}" CornerRadius="18" MaxWidth="620" MinWidth="440" MaxHeight="620" HorizontalAlignment="Center" VerticalAlignment="Center" Padding="30,26" Margin="30,50"><DockPanel>
        <TextBlock x:Name="AskTitle" DockPanel.Dock="Top" Style="{StaticResource H1}" FontSize="24"/>
        <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,22,0,0"><Button x:Name="AskNo" Tag="ask:no" Content="Cancel" Padding="18,10"/><Button x:Name="AskAlt" Tag="ask:alt" Margin="8,0,0,0" Padding="18,10" Visibility="Collapsed"/><Button x:Name="AskYes" Style="{StaticResource PrimaryPlain}" Tag="ask:yes" Margin="8,0,0,0"/></StackPanel>
        <CheckBox x:Name="AskOpt" DockPanel.Dock="Bottom" Margin="0,16,0,0" Visibility="Collapsed"/>
        <ScrollViewer x:Name="AskScroll" Style="{StaticResource Page}" Focusable="True" Margin="0,8,-14,0"><StackPanel Margin="0,0,14,0"><TextBlock x:Name="AskText" LineHeight="22" Foreground="{DynamicResource cMuted}"/>
          <Border x:Name="AskPanel" Margin="0,16,0,0" Background="{DynamicResource cBg}" CornerRadius="12" Visibility="Collapsed"><ItemsControl x:Name="AskRows" Focusable="False" ItemTemplate="{StaticResource CheckRow}"/></Border></StackPanel></ScrollViewer></DockPanel></Border>
      <Button Style="{StaticResource Cap}" Tag="win:close" Content="&#xE8BB;" HorizontalAlignment="Right" VerticalAlignment="Top" AutomationProperties.Name="Close"/></Grid>
  </Grid>
</Window>
'@
