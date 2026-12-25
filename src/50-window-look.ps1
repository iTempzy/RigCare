# =============================================================================
#  part 4   the window
# =============================================================================

# The look: black, white and gray, and lists instead of boxes. The page's color is only on the
# icon of the open page, on switches and marks, and on its main button. The text is never
# fully black on white or white on black: that is hard on the eyes.
$script:Themes = @{
    light = @{ Bg = '#FBFBFC'; Side = '#F2F2F4'; Panel = '#FFFFFF'; Raised = '#EDEDF0'; Hover = '#E7E7EB'; Line = '#E3E3E7'; Edge = '#C6C6CD'; Text = '#232327'; Muted = '#5E5E67'
               OnCyan = '#FFFFFF'; Magenta = '#C9237B'; Green = '#1B7A3D'; GreenSoft = '#E6F3EA'; Amber = '#8A5A00'; AmberSoft = '#F8EFDB'; Red = '#B3261E'; RedSoft = '#F9E7E5'; Shade = '#66101014' }
    dark  = @{ Bg = '#18181B'; Side = '#121214'; Panel = '#212125'; Raised = '#2A2A2F'; Hover = '#303036'; Line = '#2D2D32'; Edge = '#4C4C55'; Text = '#E2E2E7'; Muted = '#A5A5AF'
               OnCyan = '#141417'; Magenta = '#FE9AC2'; Green = '#7CCB92'; GreenSoft = '#1D3525'; Amber = '#E5B968'; AmberSoft = '#3A301C'; Red = '#F0A098'; RedSoft = '#40272A'; Shade = '#A6000000' }
}

# The color of each page: Tile (its icon in the sidebar) is the same in both themes, then
# for buttons and links: the color, the color under the mouse, and a soft background
$script:PageColors = @{
    home    = @{ Tile = '#217BF4'; light = @('#0062D5', '#0253B0', '#E3EEFE'); dark = @('#96C0FE', '#B6D3FE', '#1D3559') }
    apps    = @{ Tile = '#9657E8'; light = @('#8444D3', '#7030BC', '#EFE9FE'); dark = @('#C9ACFF', '#D9C6FF', '#3B2C55') }
    tweaks  = @{ Tile = '#D05A00'; light = @('#B04A00', '#963E00', '#FEE8DD'); dark = @('#F6A982', '#FEC1A4', '#4E2B19') }
    clean   = @{ Tile = '#059486'; light = @('#03766A', '#006357', '#DEF2EE'); dark = @('#86CEC2', '#A5DED5', '#193C37') }
    scan    = @{ Tile = '#6A8A00'; light = @('#536C00', '#425700', '#EDF3D6'); dark = @('#BACD7C', '#CDDD9A', '#303919') }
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
        Background="{DynamicResource cBg}" Foreground="{DynamicResource cText}" FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13"
        UseLayoutRounding="True" SnapsToDevicePixels="True" TextOptions.TextFormattingMode="Ideal">
  <shell:WindowChrome.WindowChrome>
    <shell:WindowChrome CaptionHeight="40" ResizeBorderThickness="6" GlassFrameThickness="0,0,0,1" CornerRadius="0" UseAeroCaptionButtons="False"/>
  </shell:WindowChrome.WindowChrome>
  <Window.Resources>
    <FontFamily x:Key="Icons">Segoe Fluent Icons, Segoe MDL2 Assets</FontFamily>
    <!-- RigCare's own line icons, on a grid of 24 x 24 -->
    <Geometry x:Key="iHome">M4,10.8 L10.9,4.6 A1.7,1.7 0 0 1 13.1,4.6 L20,10.8 M6,9.4 V18.2 A2,2 0 0 0 8,20.2 H16 A2,2 0 0 0 18,18.2 V9.4 M12,20 V15.6</Geometry>
    <Geometry x:Key="iApps">M5.8,4 H8.6 A1.8,1.8 0 0 1 10.4,5.8 V8.6 A1.8,1.8 0 0 1 8.6,10.4 H5.8 A1.8,1.8 0 0 1 4,8.6 V5.8 A1.8,1.8 0 0 1 5.8,4 Z M5.8,13.6 H8.6 A1.8,1.8 0 0 1 10.4,15.4 V18.2 A1.8,1.8 0 0 1 8.6,20.0 H5.8 A1.8,1.8 0 0 1 4,18.2 V15.4 A1.8,1.8 0 0 1 5.8,13.6 Z M15.4,13.6 H18.2 A1.8,1.8 0 0 1 20.0,15.4 V18.2 A1.8,1.8 0 0 1 18.2,20.0 H15.4 A1.8,1.8 0 0 1 13.6,18.2 V15.4 A1.8,1.8 0 0 1 15.4,13.6 Z M16.8,4 V10.4 M13.6,7.2 H20</Geometry>
    <Geometry x:Key="iTweaks">M4,8 H7.3 M12.7,8 H20 M7.3,8 A2.7,2.7 0 1 1 12.7,8 A2.7,2.7 0 1 1 7.3,8 Z M4,16 H11.3 M16.7,16 H20 M11.3,16 A2.7,2.7 0 1 1 16.7,16 A2.7,2.7 0 1 1 11.3,16 Z</Geometry>
    <Geometry x:Key="iClean">M19.8,4.2 L13.4,10.6 M9.9,9.2 L14.8,14.1 C14.6,17.2 12,19.7 8.4,20.2 L3.8,15.6 C4.3,12 6.8,9.4 9.9,9.2 Z M6.7,18.3 L9.2,15.6</Geometry>
    <Geometry x:Key="iScan">M12,3.6 L18.9,6.1 V11.5 C18.9,15.9 16.1,18.9 12,20.5 C7.9,18.9 5.1,15.9 5.1,11.5 V6.1 Z M8.9,11.9 L11.1,14.1 L15.2,9.9</Geometry>
    <Geometry x:Key="iStartup">M12,3.6 V11.4 M7.4,6.2 A8.1,8.1 0 1 0 16.6,6.2</Geometry>
    <Geometry x:Key="iBloat">M4.4,7 H19.6 M9.2,7 V5.6 A1.6,1.6 0 0 1 10.8,4 H13.2 A1.6,1.6 0 0 1 14.8,5.6 V7 M6.4,7 L7.1,18.3 A2,2 0 0 0 9.1,20.2 H14.9 A2,2 0 0 0 16.9,18.3 L17.6,7 M10.2,11 V16 M13.8,11 V16</Geometry>
    <Geometry x:Key="iGames">M8,6.8 H16 A5.4,5.4 0 0 1 21.3,11.2 L22,15.2 A2.5,2.5 0 0 1 17.6,17.2 L16,15.2 H8 L6.4,17.2 A2.5,2.5 0 0 1 2,15.2 L2.7,11.2 A5.4,5.4 0 0 1 8,6.8 Z M8.2,9.6 V12.4 M6.8,11 H9.6 M15.4,11.8 H15.5 M17.4,10.2 H17.5</Geometry>
    <Geometry x:Key="iNet">M3.5999999999999996,12 A8.4,8.4 0 1 1 20.4,12 A8.4,8.4 0 1 1 3.5999999999999996,12 Z M3.6,12 H20.4 M12,3.6 C14.4,6 15.5,8.9 15.5,12 C15.5,15.1 14.4,18 12,20.4 C9.6,18 8.5,15.1 8.5,12 C8.5,8.9 9.6,6 12,3.6 Z</Geometry>
    <Geometry x:Key="iRepair">M20,7 L16.9,10.1 L13.9,7.1 L17,4 A5.2,5.2 0 0 0 10.6,10.7 L4.3,17 A1.9,1.9 0 0 0 7,19.7 L13.3,13.4 A5.2,5.2 0 0 0 20,7 Z</Geometry>
    <Geometry x:Key="iWindows">M5.4,4.4 H18.599999999999998 A2,2 0 0 1 20.599999999999998,6.4 V14.200000000000003 A2,2 0 0 1 18.599999999999998,16.200000000000003 H5.4 A2,2 0 0 1 3.4,14.200000000000003 V6.4 A2,2 0 0 1 5.4,4.4 Z M12,16.4 V19.8 M8.6,20 H15.4</Geometry>
    <Geometry x:Key="iAbout">M3.5999999999999996,12 A8.4,8.4 0 1 1 20.4,12 A8.4,8.4 0 1 1 3.5999999999999996,12 Z M12,11.2 V16 M12,8 H12.05</Geometry>
    <Geometry x:Key="iShader">M12,4 L20,8.4 L12,12.8 L4,8.4 Z M4,12.4 L12,16.8 L20,12.4 M4,16.2 L12,20.6 L20,16.2</Geometry>
    <Geometry x:Key="iUpdate">M12,4 V14.8 M7.6,10.6 L12,15 L16.4,10.6 M4.6,19.8 H19.4</Geometry>
    <Geometry x:Key="iHealth">M2.8,12.4 H7.2 L9.8,6 L14,18 L16.4,12.4 H21.2</Geometry>
    <Geometry x:Key="iRestart">M19.8,12.2 A7.8,7.8 0 1 1 17.2,6.4 M17.6,3 V6.8 H13.8</Geometry>
    <Geometry x:Key="iDrive">M5.4,7 H18.6 A2.2,2.2 0 0 1 20.8,9.2 V14.8 A2.2,2.2 0 0 1 18.6,17 H5.4 A2.2,2.2 0 0 1 3.2,14.8 V9.2 A2.2,2.2 0 0 1 5.4,7 Z M6.8,12 H11.4 M16.8,12 H16.85</Geometry>
    <Geometry x:Key="iSun">M8.3,12 A3.7,3.7 0 1 1 15.7,12 A3.7,3.7 0 1 1 8.3,12 Z M12,3.4 V4.8 M12,19.2 V20.6 M3.4,12 H4.8 M19.2,12 H20.6 M5.9,5.9 L6.9,6.9 M17.1,17.1 L18.1,18.1 M18.1,5.9 L17.1,6.9 M6.9,17.1 L5.9,18.1</Geometry>
    <Geometry x:Key="iMoon">M20,14.4 A8.2,8.2 0 1 1 9.6,4 A6.6,6.6 0 0 0 20,14.4 Z</Geometry>
    <Style x:Key="Shape" TargetType="Path"><Setter Property="Width" Value="24"/><Setter Property="Height" Value="24"/><Setter Property="Stroke" Value="{DynamicResource cText}"/><Setter Property="StrokeThickness" Value="1.9"/>
      <Setter Property="StrokeStartLineCap" Value="Round"/><Setter Property="StrokeEndLineCap" Value="Round"/><Setter Property="StrokeLineJoin" Value="Round"/></Style>
    <!-- how many cards fit next to each other: set when the window changes its size -->
    <sys:Int32 x:Key="nCols">2</sys:Int32>
    <sys:Int32 x:Key="nApps">2</sys:Int32>

    <Style x:Key="Focus"><Setter Property="Control.Template"><Setter.Value><ControlTemplate>
      <Rectangle Margin="-3" RadiusX="10" RadiusY="10" Stroke="{DynamicResource cText}" StrokeThickness="2"/></ControlTemplate></Setter.Value></Setter></Style>

    <Style TargetType="TextBlock"><Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style x:Key="H1" TargetType="TextBlock"><Setter Property="FontSize" Value="25"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style x:Key="H2" TargetType="TextBlock"><Setter Property="FontSize" Value="16"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="LineHeight" Value="23"/>
      <Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style x:Key="Muted" TargetType="TextBlock"><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="FontSize" Value="13"/><Setter Property="LineHeight" Value="19"/></Style>
    <Style x:Key="Lead" TargetType="TextBlock"><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="MaxWidth" Value="640"/>
      <Setter Property="HorizontalAlignment" Value="Left"/><Setter Property="Margin" Value="0,4,0,0"/><Setter Property="LineHeight" Value="21"/></Style>
    <Style x:Key="Icon" TargetType="TextBlock"><Setter Property="FontFamily" Value="{StaticResource Icons}"/><Setter Property="FontSize" Value="16"/><Setter Property="VerticalAlignment" Value="Center"/></Style>

    <Style TargetType="ToolTip"><Setter Property="Background" Value="{DynamicResource cPanel}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="BorderBrush" Value="{DynamicResource cEdge}"/>
      <Setter Property="MaxWidth" Value="360"/><Setter Property="Padding" Value="10,6"/>
      <Setter Property="ContentTemplate"><Setter.Value><DataTemplate><TextBlock Text="{Binding}" TextWrapping="Wrap"/></DataTemplate></Setter.Value></Setter></Style>

    <!-- buttons -->
    <Style x:Key="BtnBase" TargetType="Button">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Padding" Value="15,8"/>
      <Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="Background" Value="{DynamicResource cPanel}"/><Setter Property="BorderBrush" Value="{DynamicResource cEdge}"/>
      <Setter Property="BorderThickness" Value="1"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="6" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" Padding="{TemplateBinding Padding}">
          <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsPressed" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.75"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="b" Property="Opacity" Value="0.45"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="Button" BasedOn="{StaticResource BtnBase}"><Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="PrimaryPlain" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="{DynamicResource cCyan}"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Foreground" Value="{DynamicResource cOnCyan}"/><Setter Property="FontWeight" Value="Medium"/><Setter Property="Padding" Value="17,10"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cCyanHot}"/></Trigger>
        <Trigger Property="IsEnabled" Value="False"><Setter Property="Background" Value="{DynamicResource cEdge}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/></Trigger></Style.Triggers></Style>
    <!-- the button of one line: quiet until the mouse is on it -->
    <Style x:Key="Soft" TargetType="Button" BasedOn="{StaticResource BtnBase}"><Setter Property="Padding" Value="13,7"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="BorderBrush" Value="{DynamicResource cCyan}"/><Setter Property="Foreground" Value="{DynamicResource cCyan}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="Quiet" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Background" Value="Transparent"/><Setter Property="BorderBrush" Value="Transparent"/><Setter Property="Foreground" Value="{DynamicResource cCyan}"/><Setter Property="Padding" Value="9,7"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="Link" TargetType="Button" BasedOn="{StaticResource Quiet}"><Setter Property="Foreground" Value="{DynamicResource cMuted}"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="{DynamicResource cCyan}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="Danger" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="BorderBrush" Value="{DynamicResource cRed}"/><Setter Property="Foreground" Value="{DynamicResource cRed}"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></Trigger></Style.Triggers></Style>
    <Style x:Key="Cap" TargetType="Button" BasedOn="{StaticResource BtnBase}">
      <Setter Property="Width" Value="46"/><Setter Property="Height" Value="32"/><Setter Property="Padding" Value="0"/><Setter Property="Background" Value="Transparent"/><Setter Property="BorderThickness" Value="0"/>
      <Setter Property="FontFamily" Value="{StaticResource Icons}"/><Setter Property="FontSize" Value="10"/><Setter Property="VerticalAlignment" Value="Top"/><Setter Property="Cursor" Value="Arrow"/><Setter Property="IsTabStop" Value="False"/>
      <Setter Property="shell:WindowChrome.IsHitTestVisibleInChrome" Value="True"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></Trigger></Style.Triggers></Style>

    <!-- sidebar: simple line icons (in DataContext). Only the open page shows its color. -->
    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="GroupName" Value="nav"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="10,1"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="6" Background="Transparent" Padding="10,8"><DockPanel>
          <Viewbox Width="20" Height="20" Margin="0,0,12,0"><Path x:Name="i" Style="{StaticResource Shape}" Data="{TemplateBinding DataContext}"/></Viewbox>
          <ContentPresenter VerticalAlignment="Center"/></DockPanel></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cRaised}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cHover}"/><Setter TargetName="i" Property="Stroke" Value="{Binding Background, RelativeSource={RelativeSource TemplatedParent}}"/><Setter Property="FontWeight" Value="Medium"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- the two halves of the light and dark switch -->
    <Style x:Key="Half" TargetType="RadioButton">
      <Setter Property="GroupName" Value="theme"/><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="FontSize" Value="13"/><Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="5" Background="Transparent" BorderThickness="1" BorderBrush="Transparent" Padding="0,5"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
          <Viewbox Width="16" Height="16" Margin="0,0,7,0"><Path Style="{StaticResource Shape}" Stroke="{TemplateBinding Foreground}" Data="{TemplateBinding DataContext}"/></Viewbox><ContentPresenter VerticalAlignment="Center"/></StackPanel></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="{DynamicResource cText}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{DynamicResource cPanel}"/><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cLine}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- filter tabs: words, with a line under the one that is open -->
    <Style x:Key="Chip" TargetType="RadioButton">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,20,6"/><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" Background="Transparent" BorderThickness="0,0,0,2" BorderBrush="Transparent" Padding="0,4,0,5"><ContentPresenter/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="{DynamicResource cText}"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cCyan}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>

    <!-- tick box -->
    <Style TargetType="CheckBox">
      <Setter Property="FocusVisualStyle" Value="{StaticResource Focus}"/><Setter Property="Cursor" Value="Hand"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="BorderBrush" Value="{DynamicResource cMuted}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox"><DockPanel Background="Transparent">
        <Border x:Name="b" Width="22" Height="22" CornerRadius="6" BorderThickness="1.5" BorderBrush="{TemplateBinding BorderBrush}" Background="{DynamicResource cPanel}" VerticalAlignment="Center">
          <TextBlock x:Name="k" Text="&#xE73E;" FontFamily="{StaticResource Icons}" FontSize="13" Foreground="{DynamicResource cOnCyan}" HorizontalAlignment="Center" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5" Visibility="Hidden"/></Border>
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
      <Setter Property="Background" Value="{DynamicResource cPanel}"/><Setter Property="Foreground" Value="{DynamicResource cText}"/><Setter Property="CaretBrush" Value="{DynamicResource cText}"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="BorderBrush" Value="{DynamicResource cEdge}"/><Setter Property="Padding" Value="34,0,10,0"/><Setter Property="Height" Value="36"/><Setter Property="VerticalContentAlignment" Value="Center"/><Setter Property="SelectionBrush" Value="{DynamicResource cCyan}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox">
        <Border x:Name="b" CornerRadius="6" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1"><Grid>
          <TextBlock Style="{StaticResource Icon}" Text="&#xE721;" FontSize="15" Foreground="{DynamicResource cMuted}" Margin="12,1,0,0" HorizontalAlignment="Left" IsHitTestVisible="False"/>
          <TextBlock Text="{TemplateBinding Uid}" Foreground="{DynamicResource cMuted}" Margin="37,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False" x:Name="h" Visibility="Collapsed" TextWrapping="NoWrap"/>
          <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="{TemplateBinding VerticalContentAlignment}"/></Grid></Border>
        <ControlTemplate.Triggers><Trigger Property="Text" Value=""><Setter TargetName="h" Property="Visibility" Value="Visible"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="{DynamicResource cCyan}"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter></Style>

    <Style TargetType="ProgressBar"><Setter Property="Height" Value="5"/><Setter Property="Foreground" Value="{DynamicResource cCyan}"/><Setter Property="Background" Value="{DynamicResource cRaised}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ProgressBar"><Border CornerRadius="2.5" Background="{TemplateBinding Background}" ClipToBounds="True"><Grid x:Name="PART_Track">
        <Border x:Name="PART_Indicator" CornerRadius="2.5" HorizontalAlignment="Left" Background="{TemplateBinding Foreground}"/></Grid></Border></ControlTemplate></Setter.Value></Setter></Style>

    <!-- slim scroll bar -->
    <Style x:Key="Thumb" TargetType="Thumb"><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Thumb"><Grid Background="Transparent"><Border x:Name="t" CornerRadius="2" Margin="4,0" Background="{DynamicResource cEdge}"/></Grid>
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
    <!-- a box: only for what lies over the page -->
    <Style x:Key="Panel" TargetType="Border"><Setter Property="Background" Value="{DynamicResource cPanel}"/><Setter Property="CornerRadius" Value="10"/><Setter Property="BorderThickness" Value="1"/><Setter Property="BorderBrush" Value="{DynamicResource cLine}"/></Style>
    <!-- a list lies on the page itself: a line above it, and thin lines between its rows -->
    <Style x:Key="List" TargetType="Border"><Setter Property="BorderThickness" Value="0,1,0,0"/><Setter Property="BorderBrush" Value="{DynamicResource cLine}"/></Style>
    <Style x:Key="Row" TargetType="Border"><Setter Property="Padding" Value="2,12"/><Setter Property="BorderBrush" Value="{DynamicResource cLine}"/><Setter Property="BorderThickness" Value="0,0,0,1"/><Setter Property="Background" Value="Transparent"/>
      <Style.Triggers><DataTrigger Binding="{Binding [Last]}" Value="True"><Setter Property="BorderThickness" Value="0"/></DataTrigger></Style.Triggers></Style>

    <!-- the small word next to a name: Installed, Recommended, In use -->
    <Style x:Key="Badge" TargetType="TextBlock"><Setter Property="FontSize" Value="13"/><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="TextWrapping" Value="Wrap"/>
      <Style.Triggers><DataTrigger Binding="{Binding [BadgeKind]}" Value="good"><Setter Property="Foreground" Value="{DynamicResource cGreen}"/></DataTrigger>
        <DataTrigger Binding="{Binding [BadgeKind]}" Value="warn"><Setter Property="Foreground" Value="{DynamicResource cAmber}"/></DataTrigger>
        <DataTrigger Binding="{Binding [BadgeKind]}" Value="bad"><Setter Property="Foreground" Value="{DynamicResource cRed}"/></DataTrigger></Style.Triggers></Style>
    <Style x:Key="BadgeBox" TargetType="Border"><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="Padding" Value="0,0,0,3"/>
      <Style.Triggers>
        <DataTrigger Binding="{Binding [Badge]}" Value=""><Setter Property="Visibility" Value="Collapsed"/></DataTrigger></Style.Triggers></Style>

    <!-- the picture of a line: a logo, an icon, or a letter -->
    <DataTemplate x:Key="Pic"><Grid MinWidth="30">
      <TextBlock x:Name="g" Style="{StaticResource Icon}" FontSize="20" Text="{Binding [Glyph]}" HorizontalAlignment="Center" Margin="0,4"/>
      <Border x:Name="l" Width="32" Height="32" CornerRadius="7" Background="{DynamicResource cRaised}"><TextBlock Text="{Binding [Letter]}" FontSize="15" FontWeight="Medium" Foreground="{DynamicResource cMuted}" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
      <Image x:Name="p" Source="{Binding [Icon]}" Width="32" Height="32" RenderOptions.BitmapScalingMode="HighQuality"/></Grid>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [Glyph]}" Value=""><Setter TargetName="g" Property="Visibility" Value="Collapsed"/></DataTrigger><DataTrigger Binding="{Binding [Letter]}" Value=""><Setter TargetName="l" Property="Visibility" Value="Collapsed"/></DataTrigger>
        <DataTrigger Binding="{Binding [LetterVis]}" Value="Collapsed"><Setter TargetName="l" Property="Visibility" Value="Collapsed"/><Setter TargetName="g" Property="Visibility" Value="Collapsed"/></DataTrigger>
        <DataTrigger Binding="{Binding [Icon]}" Value="{x:Null}"><Setter TargetName="p" Property="Visibility" Value="Collapsed"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- mark in front of a check: ok, warn, bad, info -->
    <Style x:Key="MarkBox" TargetType="Border"><Setter Property="Width" Value="22"/><Setter Property="Height" Value="22"/><Setter Property="VerticalAlignment" Value="Top"/></Style>
    <Style x:Key="Mark" TargetType="TextBlock" BasedOn="{StaticResource Icon}"><Setter Property="Text" Value="&#xE946;"/><Setter Property="FontSize" Value="16"/><Setter Property="Foreground" Value="{DynamicResource cMuted}"/><Setter Property="HorizontalAlignment" Value="Center"/>
      <Style.Triggers>
        <DataTrigger Binding="{Binding [Kind]}" Value="ok"><Setter Property="Text" Value="&#xE73E;"/><Setter Property="Foreground" Value="{DynamicResource cGreen}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="warn"><Setter Property="Text" Value="&#xE7BA;"/><Setter Property="Foreground" Value="{DynamicResource cAmber}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="bad"><Setter Property="Text" Value="&#xE711;"/><Setter Property="Foreground" Value="{DynamicResource cRed}"/></DataTrigger></Style.Triggers></Style>
    <DataTemplate x:Key="CheckRow"><Border Style="{StaticResource Row}" Padding="2,12"><DockPanel>
      <Border Style="{StaticResource MarkBox}" Margin="0,-2,12,-2"><TextBlock Style="{StaticResource Mark}"/></Border>
      <Button DockPanel.Dock="Right" Style="{StaticResource Soft}" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" Visibility="{Binding [CmdVis]}" Margin="12,-2,0,-2" AutomationProperties.HelpText="{Binding [Name]}"/>
      <StackPanel VerticalAlignment="Center"><TextBlock Text="{Binding [Name]}" LineHeight="20" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/></StackPanel></DockPanel></Border></DataTemplate>

    <!-- one of the files games need -->
    <DataTemplate x:Key="FileRow"><Border Padding="2,10,14,10"><DockPanel>
      <Border Style="{StaticResource MarkBox}" Margin="0,-1,12,0"><TextBlock Style="{StaticResource Mark}"/></Border>
      <StackPanel VerticalAlignment="Center"><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/>
        <Button Style="{StaticResource Soft}" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" Visibility="{Binding [CmdVis]}" HorizontalAlignment="Left" Margin="0,8,0,2" AutomationProperties.HelpText="{Binding [Name]}"/></StackPanel></DockPanel></Border></DataTemplate>

    <!-- home: the service list of this PC. One line per job: what, how often, how it stands. -->
    <DataTemplate x:Key="ServiceBox"><Border Style="{StaticResource Row}" Padding="2,8"><Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="34"/><ColumnDefinition Width="150"/><ColumnDefinition Width="4.4*"/><ColumnDefinition Width="4*"/><ColumnDefinition Width="140"/></Grid.ColumnDefinitions>
      <Viewbox Width="20" Height="20" HorizontalAlignment="Left"><Path Style="{StaticResource Shape}" Data="{Binding [Shape]}"/></Viewbox>
      <TextBlock Grid.Column="1" Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" VerticalAlignment="Center" Margin="0,0,10,0"/>
      <TextBlock Grid.Column="2" Style="{StaticResource Muted}" Text="{Binding [When]}" VerticalAlignment="Center" Margin="0,1,14,0"/>
      <DockPanel Grid.Column="3" VerticalAlignment="Center"><TextBlock x:Name="mark" Style="{StaticResource Icon}" Text="&#xE73E;" FontSize="14" Foreground="{DynamicResource cGreen}" Margin="0,2,9,0" VerticalAlignment="Top"/>
        <WrapPanel><TextBlock x:Name="say" Text="{Binding [Say]}" LineHeight="19" TextWrapping="Wrap" Margin="0,0,8,0"/><TextBlock x:Name="say2" Style="{StaticResource Muted}" Text="{Binding [Say2]}"/></WrapPanel></DockPanel>
      <Button x:Name="go" Grid.Column="4" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" Style="{StaticResource Soft}" Padding="6,7" Margin="6,0,0,0" AutomationProperties.HelpText="{Binding [Name]}"/></Grid></Border>
      <DataTemplate.Triggers>
        <DataTrigger Binding="{Binding [State]}" Value="due"><Setter TargetName="mark" Property="Text" Value="&#xE823;"/><Setter TargetName="mark" Property="Foreground" Value="{DynamicResource cAmber}"/><Setter TargetName="say" Property="Foreground" Value="{DynamicResource cAmber}"/><Setter TargetName="say" Property="FontWeight" Value="Medium"/></DataTrigger>
        <MultiDataTrigger><MultiDataTrigger.Conditions><Condition Binding="{Binding [State]}" Value="due"/><Condition Binding="{Binding [Later]}" Value="False"/></MultiDataTrigger.Conditions><Setter TargetName="go" Property="BorderBrush" Value="{DynamicResource cCyan}"/><Setter TargetName="go" Property="Foreground" Value="{DynamicResource cCyan}"/></MultiDataTrigger>
        <DataTrigger Binding="{Binding [State]}" Value="wait"><Setter TargetName="mark" Property="Text" Value="&#xE712;"/><Setter TargetName="mark" Property="Foreground" Value="{DynamicResource cMuted}"/><Setter TargetName="say" Property="Foreground" Value="{DynamicResource cMuted}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Later]}" Value="True"><Setter TargetName="mark" Property="Text" Value="&#xE946;"/><Setter TargetName="mark" Property="Foreground" Value="{DynamicResource cMuted}"/><Setter TargetName="say" Property="Foreground" Value="{DynamicResource cText}"/><Setter TargetName="say" Property="FontWeight" Value="Normal"/></DataTrigger>
      </DataTemplate.Triggers></DataTemplate>

    <DataTemplate x:Key="DriveRow"><Border Style="{StaticResource Row}" Padding="2,14,18,15"><DockPanel>
      <Viewbox Width="20" Height="20" Margin="0,1,14,0" VerticalAlignment="Top"><Path Style="{StaticResource Shape}" Data="{StaticResource iDrive}"/></Viewbox>
      <StackPanel><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}"/>
      <ProgressBar Value="{Binding [Pct], Mode=OneWay}" Maximum="100" Margin="0,8,0,0" x:Name="p"/></StackPanel></DockPanel></Border>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [Kind]}" Value="warn"><Setter TargetName="p" Property="Foreground" Value="{DynamicResource cAmber}"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- apps: a click anywhere on one ticks it (Tag "card"). A ticked one gets the color of the page. -->
    <Style x:Key="AppCard" TargetType="Border"><Setter Property="Background" Value="Transparent"/><Setter Property="CornerRadius" Value="8"/><Setter Property="Tag" Value="card"/><Setter Property="Cursor" Value="Hand"/>
      <Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Background" Value="{DynamicResource cRaised}"/></Trigger>
        <DataTrigger Binding="{Binding [Sel]}" Value="True"><Setter Property="Background" Value="{DynamicResource cHover}"/></DataTrigger></Style.Triggers></Style>
    <DataTemplate x:Key="AppRow"><Border x:Name="card" Style="{StaticResource AppCard}" Margin="0,0,8,4" Padding="10,10,10,6"><Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="50"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <Grid Grid.RowSpan="3" Width="38" Height="38" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="0,2,0,0"><Border CornerRadius="8" Background="{DynamicResource cRaised}" Visibility="{Binding [LetterVis]}"><TextBlock Text="{Binding [Letter]}" FontSize="16" FontWeight="Medium" Foreground="{DynamicResource cMuted}" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <Image Source="{Binding [Icon]}" RenderOptions.BitmapScalingMode="HighQuality"/></Grid>
      <WrapPanel Grid.Column="1"><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap" Margin="0,0,8,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" FontSize="12" Text="{Binding [Badge]}"/></Border></WrapPanel>
      <CheckBox x:Name="box" Grid.Column="2" IsChecked="{Binding [Sel], Mode=TwoWay}" Tag="app:pick" Margin="8,0,-10,0" VerticalAlignment="Top" AutomationProperties.Name="{Binding [Name]}"/>
      <TextBlock Grid.Row="1" Grid.Column="1" Grid.ColumnSpan="2" Style="{StaticResource Muted}" FontSize="13" Text="{Binding [Text]}" Margin="0,1,-4,0"/>
      <WrapPanel Grid.Row="2" Grid.Column="1" Grid.ColumnSpan="2" Margin="0,2,0,0">
        <Button Style="{StaticResource Link}" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" Visibility="{Binding [CmdVis]}" Margin="-8,0,4,0" FontSize="13" Padding="8,4,8,5" AutomationProperties.HelpText="{Binding [Name]}"/>
        <Button x:Name="web" Style="{StaticResource Link}" Tag="app:web" Content="Website" Visibility="{Binding [WebVis]}" FontSize="13" Padding="8,4,8,5" ToolTip="{Binding [Url]}" AutomationProperties.HelpText="{Binding [Name]}"/>
        <Button Style="{StaticResource Link}" Tag="app:remove" Content="Uninstall" Visibility="{Binding [RemoveVis]}" FontSize="13" Padding="8,4,8,5" AutomationProperties.HelpText="{Binding [Name]}"/></WrapPanel></Grid></Border>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [CmdVis]}" Value="Collapsed"><Setter TargetName="web" Property="Margin" Value="-8,0,0,0"/></DataTrigger>
        <Trigger SourceName="card" Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="{DynamicResource cCyan}"/></Trigger></DataTemplate.Triggers></DataTemplate>

    <!-- a row with a switch and details -->
    <DataTemplate x:Key="SwitchRow"><Border Style="{StaticResource Row}"><StackPanel><DockPanel>
      <ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource Pic}" Visibility="{Binding [PicVis]}" Margin="0,0,14,0" VerticalAlignment="Center"/>
      <CheckBox DockPanel.Dock="Right" Style="{StaticResource Switch}" IsChecked="{Binding [On], Mode=TwoWay}" IsEnabled="{Binding [Can]}" Tag="{Binding [Cmd]}" Margin="14,0,0,0" AutomationProperties.Name="{Binding [Name]}"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Link}" Tag="row:more" Content="{Binding [MoreText]}" Visibility="{Binding [MoreBtn]}" Margin="10,-3,0,-3" AutomationProperties.HelpText="{Binding [Name]}"/>
      <StackPanel VerticalAlignment="Center"><WrapPanel><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap" Margin="0,0,10,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" Text="{Binding [Badge]}"/></Border></WrapPanel>
        <TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/></StackPanel></DockPanel>
      <Border x:Name="more" Visibility="{Binding [MoreVis]}" Margin="0,12,0,4" Padding="16,13" CornerRadius="6" Background="{DynamicResource cSide}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="112"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <TextBlock Style="{StaticResource Muted}" Text="What it does"/><TextBlock Grid.Column="1" Text="{Binding [Does]}" FontSize="13" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="1" Style="{StaticResource Muted}" Text="You notice" Margin="0,8,0,0"/><TextBlock Grid.Row="1" Grid.Column="1" Text="{Binding [Notice]}" FontSize="13" Margin="0,8,0,0" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="2" Style="{StaticResource Muted}" Text="Downside" Margin="0,8,0,0"/><TextBlock Grid.Row="2" Grid.Column="1" Text="{Binding [Down]}" FontSize="13" Margin="0,8,0,0" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="3" Style="{StaticResource Muted}" Text="It changes" Margin="0,8,0,0"/><TextBlock Grid.Row="3" Grid.Column="1" Text="{Binding [Where]}" Margin="0,9,0,0" FontSize="13" Foreground="{DynamicResource cMuted}" TextWrapping="Wrap"/></Grid></Border>
      </StackPanel></Border></DataTemplate>

    <!-- a row with a tick box and a size. A click anywhere on it ticks it (Tag "card"). -->
    <DataTemplate x:Key="PickRow"><Border x:Name="card" Style="{StaticResource Row}" Tag="card" Cursor="Hand" Padding="2,10"><DockPanel>
      <CheckBox x:Name="box" IsChecked="{Binding [Sel], Mode=TwoWay}" IsEnabled="{Binding [Can]}" Tag="{Binding [Cmd]}" Margin="0,0,6,0" AutomationProperties.Name="{Binding [Name]}"/>
      <ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource Pic}" Visibility="{Binding [PicVis]}" Margin="0,0,14,0" VerticalAlignment="Center"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Soft}" Tag="{Binding [Cmd2]}" Content="{Binding [Cmd2Text]}" Visibility="{Binding [Cmd2Vis]}" Margin="14,-4,0,-4" AutomationProperties.HelpText="{Binding [Name]}"/>
      <TextBlock DockPanel.Dock="Right" Text="{Binding [Size]}" FontWeight="Medium" VerticalAlignment="Center" Margin="14,0,0,0" TextWrapping="NoWrap"/>
      <StackPanel VerticalAlignment="Center"><WrapPanel><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap" Margin="0,0,10,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" Text="{Binding [Badge]}"/></Border></WrapPanel>
        <TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/></StackPanel></DockPanel></Border>
      <DataTemplate.Triggers><Trigger SourceName="card" Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="{DynamicResource cCyan}"/></Trigger>
        <DataTrigger Binding="{Binding [Can]}" Value="False"><Setter TargetName="card" Property="Cursor" Value="Arrow"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- a row with a button -->
    <DataTemplate x:Key="ActRow"><Border Style="{StaticResource Row}"><DockPanel>
      <ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource Pic}" Visibility="{Binding [PicVis]}" Margin="0,0,14,0" VerticalAlignment="Center"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Soft}" Tag="{Binding [Cmd]}" Content="{Binding [CmdText]}" IsEnabled="{Binding [Can]}" Visibility="{Binding [CmdVis]}" Margin="16,0,0,0" MinWidth="86" AutomationProperties.HelpText="{Binding [Name]}"/>
      <Button DockPanel.Dock="Right" Style="{StaticResource Link}" Tag="{Binding [Cmd2]}" Content="{Binding [Cmd2Text]}" Visibility="{Binding [Cmd2Vis]}" Margin="16,0,-8,0" AutomationProperties.HelpText="{Binding [Name]}"/>
      <StackPanel VerticalAlignment="Center"><WrapPanel><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap" Margin="0,0,10,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" Text="{Binding [Badge]}"/></Border></WrapPanel>
        <TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}" MaxWidth="660" HorizontalAlignment="Left"/></StackPanel></DockPanel></Border></DataTemplate>

    <!-- something the virus scan found: what it is, and Keep or Remove -->
    <DataTemplate x:Key="FindRow"><Border Style="{StaticResource Row}"><StackPanel><DockPanel>
      <Border Style="{StaticResource MarkBox}" Margin="0,-1,12,0"><TextBlock Style="{StaticResource Mark}"/></Border>
      <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Top" Margin="14,-3,0,-3">
        <Button Style="{StaticResource Link}" Tag="row:more" Content="{Binding [MoreText]}" AutomationProperties.HelpText="{Binding [Name]}"/>
        <Button Style="{StaticResource Soft}" Tag="scan:keep" Content="Keep" IsEnabled="{Binding [Can]}" Margin="6,0,0,0" MinWidth="70" AutomationProperties.HelpText="{Binding [Name]}"/>
        <Button Style="{StaticResource Soft}" Tag="scan:remove" Content="{Binding [CmdText]}" IsEnabled="{Binding [Can]}" Visibility="{Binding [CmdVis]}" Margin="6,0,0,0" MinWidth="86" AutomationProperties.HelpText="{Binding [Name]}"/></StackPanel>
      <StackPanel><WrapPanel><TextBlock Text="{Binding [Name]}" FontWeight="Medium" LineHeight="20" TextWrapping="Wrap" Margin="0,0,10,0"/><Border Style="{StaticResource BadgeBox}"><TextBlock Style="{StaticResource Badge}" Text="{Binding [Badge]}"/></Border></WrapPanel>
        <TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}" MaxWidth="660" HorizontalAlignment="Left"/></StackPanel></DockPanel>
      <Border x:Name="more" Visibility="{Binding [MoreVis]}" Margin="34,12,0,4" Padding="16,13" CornerRadius="6" Background="{DynamicResource cSide}"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="112"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <TextBlock Style="{StaticResource Muted}" Text="What it can do"/><TextBlock Grid.Column="1" Text="{Binding [Does]}" FontSize="13" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="1" Style="{StaticResource Muted}" Text="What to do" Margin="0,8,0,0"/><TextBlock Grid.Row="1" Grid.Column="1" Text="{Binding [Advice]}" FontSize="13" Margin="0,8,0,0" MaxWidth="620" HorizontalAlignment="Left" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="2" Style="{StaticResource Muted}" Text="Where" Margin="0,8,0,0"/><TextBlock Grid.Row="2" Grid.Column="1" Text="{Binding [Where]}" FontSize="13" Margin="0,8,0,0" TextWrapping="Wrap"/>
        <TextBlock Grid.Row="3" Style="{StaticResource Muted}" Text="{Binding [SeenAs]}" Margin="0,8,0,0"/><TextBlock Grid.Row="3" Grid.Column="1" Text="{Binding [SeenText]}" Margin="0,8,0,0" FontSize="13" Foreground="{DynamicResource cMuted}" TextWrapping="Wrap"/>
        <WrapPanel Grid.Row="4" Grid.Column="1" Margin="-9,8,0,-4"><Button Style="{StaticResource Link}" Tag="scan:folder" Content="Open its folder" Visibility="{Binding [FolderVis]}" Padding="9,4" AutomationProperties.HelpText="{Binding [Name]}"/><Button Style="{StaticResource Link}" Tag="scan:about" Content="{Binding [AboutText]}" Visibility="{Binding [AboutVis]}" Padding="9,4" AutomationProperties.HelpText="{Binding [Name]}"/></WrapPanel></Grid></Border>
      </StackPanel></Border></DataTemplate>

    <!-- one place on the way to Europe, and how long the trip takes -->
    <DataTemplate x:Key="PlaceRow"><Grid Margin="2,7"><Grid.ColumnDefinitions><ColumnDefinition Width="150"/><ColumnDefinition Width="*"/><ColumnDefinition Width="90"/></Grid.ColumnDefinitions>
      <TextBlock x:Name="n" Text="{Binding [Name]}" VerticalAlignment="Center"/><ProgressBar x:Name="p" Grid.Column="1" Value="{Binding [Pct], Mode=OneWay}" Maximum="100" Background="Transparent" VerticalAlignment="Center"/>
      <TextBlock x:Name="s" Grid.Column="2" Text="{Binding [Size]}" HorizontalAlignment="Right" VerticalAlignment="Center"/></Grid>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [Main]}" Value="False"><Setter TargetName="p" Property="Foreground" Value="{DynamicResource cEdge}"/></DataTrigger>
        <DataTrigger Binding="{Binding [Main]}" Value="True"><Setter TargetName="n" Property="FontWeight" Value="Medium"/><Setter TargetName="s" Property="FontWeight" Value="Medium"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- what uses the PC right now -->
    <DataTemplate x:Key="SlowRow"><Border Style="{StaticResource Row}" Padding="2,9"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="90"/><ColumnDefinition Width="100"/><ColumnDefinition Width="110"/><ColumnDefinition Width="96"/></Grid.ColumnDefinitions>
      <TextBlock Text="{Binding [Name]}" ToolTip="{Binding [Name]}" VerticalAlignment="Center" FontWeight="Medium" TextWrapping="NoWrap" TextTrimming="CharacterEllipsis"/>
      <TextBlock Grid.Column="1" Text="{Binding [Cpu]}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
      <TextBlock Grid.Column="2" Text="{Binding [Ram]}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
      <TextBlock Grid.Column="3" Text="{Binding [Gpu]}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
      <Button Grid.Column="4" Style="{StaticResource Soft}" Content="Close" Tag="slow:close" Visibility="{Binding [CmdVis]}" HorizontalAlignment="Right" Padding="13,5" AutomationProperties.HelpText="{Binding [Name]}"/></Grid></Border></DataTemplate>

    <DataTemplate x:Key="GuideRow"><StackPanel>
      <Border x:Name="set" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="2,9" Margin="0,4,0,0" Visibility="Collapsed"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="280"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <TextBlock Text="{Binding [Name]}" TextWrapping="Wrap" Margin="0,0,12,0"/><TextBlock Grid.Column="1" Text="{Binding [Text]}" FontWeight="Medium" TextWrapping="Wrap"/></Grid></Border>
      <TextBlock x:Name="line" Text="{Binding [Text]}" LineHeight="20" TextWrapping="Wrap" Margin="2,16,18,6" FontWeight="Medium" Visibility="Collapsed"/>
      <TextBlock x:Name="note" Style="{StaticResource Muted}" Text="{Binding [Text]}" Margin="2,-5,18,9" Visibility="Collapsed" MaxWidth="680" HorizontalAlignment="Left"/></StackPanel>
      <DataTemplate.Triggers><DataTrigger Binding="{Binding [Kind]}" Value="set"><Setter TargetName="set" Property="Visibility" Value="Visible"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="line"><Setter TargetName="line" Property="Visibility" Value="Visible"/></DataTrigger>
        <DataTrigger Binding="{Binding [Kind]}" Value="note"><Setter TargetName="note" Property="Visibility" Value="Visible"/></DataTrigger></DataTemplate.Triggers></DataTemplate>

    <!-- groups: a heading, then its rows. A long group comes in pieces: only the first has the line
         above it (Edge), only the last the space after it (Gap). -->
    <DataTemplate x:Key="GroupHead"><DockPanel Margin="0,0,0,10"><Button DockPanel.Dock="Right" Style="{StaticResource Link}" Tag="pick:all" Content="{Binding [AllText]}" Visibility="{Binding [AllVis]}" VerticalAlignment="Bottom" Padding="9,3" Margin="14,-6,0,-6" AutomationProperties.HelpText="{Binding [Name]}"/>
      <StackPanel><TextBlock Style="{StaticResource H2}" Text="{Binding [Name]}"/><TextBlock Style="{StaticResource Muted}" Text="{Binding [Text]}" Visibility="{Binding [TextVis]}"/></StackPanel></DockPanel></DataTemplate>
    <DataTemplate x:Key="GroupSwitch"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}"/>
      <Border Style="{StaticResource List}" BorderThickness="{Binding [Edge]}"><ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource SwitchRow}"/></Border></StackPanel></DataTemplate>
    <DataTemplate x:Key="GroupPick"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}"/>
      <Border Style="{StaticResource List}" BorderThickness="{Binding [Edge]}"><ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource PickRow}"/></Border></StackPanel></DataTemplate>
    <DataTemplate x:Key="GroupAct"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}"/>
      <Border Style="{StaticResource List}" BorderThickness="{Binding [Edge]}"><ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource ActRow}"/></Border></StackPanel></DataTemplate>
    <DataTemplate x:Key="GroupFind"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}"/>
      <Border Style="{StaticResource List}" BorderThickness="{Binding [Edge]}"><ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource FindRow}"/></Border></StackPanel></DataTemplate>
    <!-- one line of app cards, the first one of a group with its heading -->
    <DataTemplate x:Key="GroupApp"><StackPanel Margin="{Binding [Gap]}"><ContentPresenter Content="{Binding}" ContentTemplate="{StaticResource GroupHead}" Visibility="{Binding [NameVis]}" Margin="10,0,12,0"/>
      <ItemsControl Focusable="False" ItemsSource="{Binding [Rows]}" ItemTemplate="{StaticResource AppRow}"><ItemsControl.ItemsPanel><ItemsPanelTemplate><UniformGrid Rows="1" Columns="{DynamicResource nApps}"/></ItemsPanelTemplate></ItemsControl.ItemsPanel></ItemsControl></StackPanel></DataTemplate>
  </Window.Resources>

  <Grid x:Name="Root"><Grid.ColumnDefinitions><ColumnDefinition Width="224"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <!-- sidebar -->
    <Border Background="{DynamicResource cSide}"><DockPanel>
      <Canvas x:Name="Logo" DockPanel.Dock="Top" Width="164" Height="20" Margin="20,24,0,4" HorizontalAlignment="Left"/>
      <TextBlock DockPanel.Dock="Top" Style="{StaticResource Muted}" Text="made by Temp" Margin="20,4,0,12" FontSize="13"/>
      <StackPanel DockPanel.Dock="Bottom" Margin="0,4,0,12">
        <Border x:Name="UpdateBox" Visibility="Collapsed" Margin="12,0,12,6" Padding="12,7,8,7" CornerRadius="6" Background="{DynamicResource cPanel}"><DockPanel>
          <Button x:Name="UpdateBtn" DockPanel.Dock="Right" Style="{StaticResource Soft}" Tag="about:update" Content="Update" Padding="10,6" Margin="8,0,0,0"/><TextBlock x:Name="UpdateText" FontSize="13" VerticalAlignment="Center"/></DockPanel></Border>
        <Border Margin="10,0,10,8" Padding="3" CornerRadius="7" Background="{DynamicResource cHover}"><UniformGrid Rows="1">
          <RadioButton x:Name="ThemeLight" Style="{StaticResource Half}" DataContext="{StaticResource iSun}" Tag="theme:light" Content="Light" IsChecked="True" AutomationProperties.Name="Light mode"/>
          <RadioButton x:Name="ThemeDark" Style="{StaticResource Half}" DataContext="{StaticResource iMoon}" Tag="theme:dark" Content="Dark" AutomationProperties.Name="Dark mode"/></UniformGrid></Border>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pAbout}" DataContext="{StaticResource iAbout}" Tag="go:about" Content="About and settings"/></StackPanel>
      <ScrollViewer Style="{StaticResource Page}"><StackPanel>
        <RadioButton x:Name="NavHome" Style="{StaticResource Nav}" Background="{DynamicResource pHome}" DataContext="{StaticResource iHome}" Tag="go:home" Content="Home" IsChecked="True"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pApps}" DataContext="{StaticResource iApps}" Tag="go:apps" Content="Apps"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pTweaks}" DataContext="{StaticResource iTweaks}" Tag="go:tweaks" Content="Tweaks"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pClean}" DataContext="{StaticResource iClean}" Tag="go:clean" Content="Clean up"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pScan}" DataContext="{StaticResource iScan}" Tag="go:scan" Content="Virus scan"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pStartup}" DataContext="{StaticResource iStartup}" Tag="go:startup" Content="Startup apps"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pBloat}" DataContext="{StaticResource iBloat}" Tag="go:bloat" Content="Bloatware"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pGames}" DataContext="{StaticResource iGames}" Tag="go:games" Content="Games"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pNet}" DataContext="{StaticResource iNet}" Tag="go:net" Content="Internet"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pRepair}" DataContext="{StaticResource iRepair}" Tag="go:repair" Content="Repair"/>
        <RadioButton Style="{StaticResource Nav}" Background="{DynamicResource pWindows}" DataContext="{StaticResource iWindows}" Tag="go:windows" Content="Windows"/>
      </StackPanel></ScrollViewer></DockPanel></Border>

    <Grid Grid.Column="1"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <StackPanel Grid.RowSpan="3" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Panel.ZIndex="5">
        <Button Style="{StaticResource Cap}" Tag="win:min" Content="&#xE921;" AutomationProperties.Name="Minimize"/>
        <Button x:Name="MaxBtn" Style="{StaticResource Cap}" Tag="win:max" Content="&#xE922;" AutomationProperties.Name="Maximize"/>
        <Button Style="{StaticResource Cap}" Tag="win:close" Content="&#xE8BB;" AutomationProperties.Name="Close"/></StackPanel>
      <Border x:Name="LookBar" Visibility="Collapsed" Background="{DynamicResource cAmberSoft}" Padding="34,9,150,9"><DockPanel>
        <Button DockPanel.Dock="Right" Tag="app:elevate" Content="Restart as admin" shell:WindowChrome.IsHitTestVisibleInChrome="True"/>
        <TextBlock Text="Look-only mode: RigCare was not given admin rights, so it can check things but not change them." VerticalAlignment="Center" FontSize="13" Margin="0,0,14,0"/></DockPanel></Border>

      <Grid x:Name="Pages" Grid.Row="1" Margin="38,42,26,0">
        <!-- home -->
        <DockPanel x:Name="P_home">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,20">
            <Button x:Name="QuickBtn" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="quick:plan" Content="Quick Boost" Padding="22,12" Margin="16,0,0,0" VerticalAlignment="Center" ToolTip="Cleans up, clears old shaders and switches on the recommended tweaks. It shows the list first."/>
            <StackPanel VerticalAlignment="Center"><TextBlock x:Name="HomeTitle" Style="{StaticResource H1}" Text="Checking this PC"/><TextBlock x:Name="HomeSay" Style="{StaticResource Lead}" Foreground="{DynamicResource cText}"/><TextBlock x:Name="HomePc" Style="{StaticResource Lead}" FontSize="13" Text="Looking at this PC"/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,24">
            <Border Style="{StaticResource List}"><ItemsControl x:Name="HomeBoxes" Focusable="False" ItemTemplate="{StaticResource ServiceBox}"/></Border>
            <Grid Margin="0,30,0,0"><Grid.ColumnDefinitions><ColumnDefinition Width="3*"/><ColumnDefinition Width="44"/><ColumnDefinition Width="2*"/></Grid.ColumnDefinitions>
              <StackPanel><DockPanel Margin="0,0,0,10"><Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="home:report" Content="Save as a report" Margin="0,-8,0,-6"/><TextBlock Style="{StaticResource H2}" Text="PC check"/></DockPanel>
                <Border Style="{StaticResource List}"><Grid><TextBlock x:Name="CheckWait" Style="{StaticResource Muted}" Text="Checking RAM, screen, drivers and drives" Margin="2,15"/><ItemsControl x:Name="HomeChecks" Focusable="False" ItemTemplate="{StaticResource CheckRow}"/></Grid></Border></StackPanel>
              <StackPanel Grid.Column="2"><TextBlock Style="{StaticResource H2}" Text="Drives" Margin="0,0,0,10"/>
                <Border Style="{StaticResource List}"><ItemsControl x:Name="HomeDrives" Focusable="False" ItemTemplate="{StaticResource DriveRow}"/></Border>
                <TextBlock x:Name="HomeFreed" Style="{StaticResource Muted}" Margin="2,12,0,0"/></StackPanel></Grid>
          </StackPanel></ScrollViewer></DockPanel>

        <!-- apps -->
        <DockPanel x:Name="P_apps" Visibility="Collapsed">
          <StackPanel DockPanel.Dock="Top" Margin="0,0,12,10"><DockPanel>
              <StackPanel DockPanel.Dock="Right" Width="224" Margin="18,2,0,0"><TextBox x:Name="AppSearch" Uid="Search apps" AutomationProperties.Name="Search apps"/><WrapPanel x:Name="AppLists" HorizontalAlignment="Right" Margin="0,4,0,-4"/></StackPanel>
              <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Apps"/><TextBlock Style="{StaticResource Lead}" Text="Tick what you want and install it in one go. Every app comes from its own maker through winget."/></StackPanel></DockPanel>
            <WrapPanel x:Name="AppCats" Margin="0,16,-6,0"/></StackPanel>
          <Border DockPanel.Dock="Bottom" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="0,12" Margin="0,0,12,0"><DockPanel>
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" Margin="10,0,0,0"><Button Style="{StaticResource Quiet}" Tag="apps:none" Content="Clear" x:Name="AppsClear"/>
              <Button x:Name="AppsGo" Style="{StaticResource PrimaryPlain}" Tag="apps:install" Content="Install" IsEnabled="False" Margin="8,0,0,0"/></StackPanel>
            <WrapPanel x:Name="AppSets" VerticalAlignment="Center"><TextBlock Style="{StaticResource Muted}" Text="Start from a set:" VerticalAlignment="Center" Margin="0,0,4,0"/></WrapPanel></DockPanel></Border>
          <DockPanel DockPanel.Dock="Top" Margin="0,2,12,0"><Button x:Name="AppAll" DockPanel.Dock="Right" Tag="apps:all" VerticalAlignment="Top" Margin="14,0,0,12" Padding="13,6" Visibility="Collapsed"/>
            <TextBlock x:Name="AppNote" Style="{StaticResource Muted}" VerticalAlignment="Center" Margin="0,0,0,12" Visibility="Collapsed"/></DockPanel>
          <ItemsControl x:Name="AppGroups" Style="{StaticResource Long}" Margin="-10,0,0,0" ItemTemplate="{StaticResource GroupApp}"/></DockPanel>

        <!-- tweaks -->
        <DockPanel x:Name="P_tweaks" Visibility="Collapsed">
          <StackPanel DockPanel.Dock="Top" Margin="0,0,12,12"><DockPanel>
              <TextBox x:Name="TweakSearch" DockPanel.Dock="Right" Width="224" VerticalAlignment="Top" Margin="18,2,0,0" Uid="Search tweaks" AutomationProperties.Name="Search tweaks"/>
              <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Tweaks"/><TextBlock Style="{StaticResource Lead}" Text="The switches show how this PC is set now. Switching off puts your old setting back."/></StackPanel></DockPanel>
            <DockPanel Margin="0,16,0,0"><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button x:Name="TweakUndo" Style="{StaticResource Quiet}" Tag="tweak:undoall" Content="Put everything back"/>
                <Button x:Name="TweakRec" Style="{StaticResource PrimaryPlain}" Tag="tweak:rec" Content="Switch on the recommended ones" Margin="8,0,0,0"/></StackPanel><WrapPanel x:Name="TweakCats" VerticalAlignment="Center" Margin="0,6,0,0"/></DockPanel></StackPanel>
          <TextBlock x:Name="TweakNote" DockPanel.Dock="Top" Style="{StaticResource Muted}" Text="Reading this PC's settings" Margin="0,4,12,14"/><ItemsControl x:Name="TweakGroups" Style="{StaticResource Long}" ItemTemplate="{StaticResource GroupSwitch}"/></DockPanel>

        <!-- clean -->
        <DockPanel x:Name="P_clean" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <Button DockPanel.Dock="Right" Tag="clean:scan" Content="Scan again" VerticalAlignment="Center" Margin="18,10,0,0"/>
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Clean up"/><TextBlock Style="{StaticResource Lead}" Text="Temp files and caches. Your files, passwords, logins, history and game saves are never listed."/></StackPanel></DockPanel>
          <Border DockPanel.Dock="Bottom" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="0,12" Margin="0,0,12,0"><DockPanel><Button x:Name="CleanGo" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="clean:go" Content="Clean" IsEnabled="False"/><Button x:Name="CleanLast" DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="clean:last" Content="What the last cleanup deleted" Visibility="Collapsed" Margin="0,0,8,0"/>
            <TextBlock x:Name="CleanSum" Style="{StaticResource Muted}" VerticalAlignment="Center"/></DockPanel></Border>
          <TextBlock x:Name="CleanNote" DockPanel.Dock="Top" Style="{StaticResource Muted}" Margin="0,0,12,14"/><ItemsControl x:Name="CleanGroups" Style="{StaticResource Long}" ItemTemplate="{StaticResource GroupPick}"/></DockPanel>

        <!-- virus scan -->
        <DockPanel x:Name="P_scan" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18"><Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="open:windowsdefender://threat" Content="Open Windows Security" VerticalAlignment="Center" Margin="18,10,0,0"/>
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Virus scan"/><TextBlock Style="{StaticResource Lead}" Text="Microsoft's virus engine looks at the files, and RigCare at the places where viruses hide. Nothing goes before you say so."/></StackPanel></DockPanel>
          <ScrollViewer x:Name="ScanScroll" Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16">
            <Border Style="{StaticResource List}" Margin="0,0,0,24"><ItemsControl x:Name="ScanShield" Focusable="False" ItemTemplate="{StaticResource CheckRow}"/></Border>
            <StackPanel x:Name="ScanRun" Visibility="Collapsed" Margin="0,0,0,30">
              <DockPanel><Button x:Name="ScanStop" DockPanel.Dock="Right" Tag="scan:stop" Content="Stop" Margin="20,0,0,0" VerticalAlignment="Center"/>
                <StackPanel><DockPanel><TextBlock x:Name="ScanPct" DockPanel.Dock="Right" Style="{StaticResource H2}"/><TextBlock x:Name="ScanHead" Style="{StaticResource H2}"/></DockPanel>
                  <ProgressBar x:Name="ScanBar" Maximum="100" Margin="0,8,0,8"/>
                  <TextBlock x:Name="ScanNow" Style="{StaticResource Muted}" TextWrapping="NoWrap" TextTrimming="CharacterEllipsis"/><TextBlock x:Name="ScanTime" Style="{StaticResource Muted}"/></StackPanel></DockPanel></StackPanel>
            <StackPanel x:Name="ScanEnd" Visibility="Collapsed" Margin="0,0,0,26">
              <DockPanel><Button x:Name="ScanAll" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="scan:all" Content="Remove all dangerous ones" Visibility="Collapsed" Margin="20,0,0,0" VerticalAlignment="Center"/>
                <StackPanel><TextBlock x:Name="ScanTitle" Style="{StaticResource H2}"/><TextBlock x:Name="ScanSum" Style="{StaticResource Muted}"/></StackPanel></DockPanel></StackPanel>
            <ItemsControl x:Name="ScanFinds" Focusable="False" ItemTemplate="{StaticResource GroupFind}"/>
            <StackPanel x:Name="ScanPick">
              <WrapPanel x:Name="ScanTabs" Margin="0,0,0,8"/>
              <TextBlock x:Name="ScanSay" Style="{StaticResource Muted}" MaxWidth="680" HorizontalAlignment="Left" Margin="0,0,0,10"/>
              <Border x:Name="ScanPartsBox" Style="{StaticResource List}" Margin="0,4,0,0" Visibility="Collapsed"><ItemsControl x:Name="ScanParts" Focusable="False" ItemTemplate="{StaticResource PickRow}"/></Border>
              <WrapPanel x:Name="ScanAdd" Margin="0,10,0,0" Visibility="Collapsed"><Button Style="{StaticResource Soft}" Tag="scan:folderadd" Content="Add a folder"/><Button Style="{StaticResource Soft}" Tag="scan:fileadd" Content="Add a file" Margin="6,0,0,0"/></WrapPanel>
              <DockPanel Margin="0,14,0,30"><Button x:Name="ScanGo" DockPanel.Dock="Left" Style="{StaticResource PrimaryPlain}" Tag="scan:go" Content="Start the quick scan"/>
                <CheckBox x:Name="ScanEasy" Content="Go easy on the PC. Slower, but it leaves power for a game." Margin="20,0,0,0" VerticalAlignment="Center"/></DockPanel></StackPanel>
            <ItemsControl x:Name="ScanLists" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/>
            <DockPanel Margin="0,0,0,6"><Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="scan:offline" Content="Scan before Windows starts" VerticalAlignment="Center" Margin="18,0,0,0"/>
              <TextBlock Style="{StaticResource Muted}" VerticalAlignment="Center" Text="No scanner finds everything. For a virus that comes back or cannot be removed, there is a scan that runs before Windows starts."/></DockPanel>
          </StackPanel></ScrollViewer></DockPanel>

        <!-- startup -->
        <DockPanel x:Name="P_startup" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="open:ms-settings:startupapps" Content="Open in Windows Settings" VerticalAlignment="Center" Margin="18,10,0,0"/>
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Startup apps"/><TextBlock Style="{StaticResource Lead}" Text="Fewer apps here, a faster start. One you switch off stays installed."/></StackPanel></DockPanel>
          <TextBlock x:Name="StartNote" DockPanel.Dock="Top" Style="{StaticResource Muted}" Text="Reading the list" Margin="0,0,12,14"/><ItemsControl x:Name="StartGroups" Style="{StaticResource Long}" ItemTemplate="{StaticResource GroupSwitch}"/></DockPanel>

        <!-- bloatware -->
        <DockPanel x:Name="P_bloat" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Bloatware"/><TextBlock Style="{StaticResource Lead}" Text="Apps that came with the PC. They go for your account only, and most can be put back below."/></StackPanel></DockPanel>
          <Border DockPanel.Dock="Bottom" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="0,12" Margin="0,0,12,0"><DockPanel><Button x:Name="BloatGo" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="bloat:remove" Content="Remove" IsEnabled="False" Margin="14,0,0,0"/>
            <TextBlock Style="{StaticResource Muted}" VerticalAlignment="Center" Text="The Store, Xbox apps, Photos, Calculator and other apps Windows or games need are never listed."/></DockPanel></Border>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16"><TextBlock x:Name="BloatNote" Style="{StaticResource Muted}" Text="Looking for preinstalled apps" Margin="0,0,0,14"/><ItemsControl x:Name="BloatGroups" Focusable="False" ItemTemplate="{StaticResource GroupPick}"/><ItemsControl x:Name="BloatBack" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/></StackPanel></ScrollViewer></DockPanel>

        <!-- games -->
        <DockPanel x:Name="P_games" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Games"/><TextBlock Style="{StaticResource Lead}" Text="For when a game stutters, will not start, or could look and run better."/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16">
            <Border><StackPanel>
              <DockPanel Margin="0,0,0,14"><Button x:Name="SlowBtn" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="slow:scan" Content="Measure" Margin="18,0,0,0"/><StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H2}" Text="What is slowing this PC down right now"/><TextBlock x:Name="SlowNote" Style="{StaticResource Muted}" Text="Measures every app for two seconds. Do it while the game is running."/></StackPanel></DockPanel>
              <Border x:Name="SlowPanel" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Visibility="Collapsed"><StackPanel>
                <Border Style="{StaticResource Row}" Padding="2,8"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="90"/><ColumnDefinition Width="100"/><ColumnDefinition Width="110"/><ColumnDefinition Width="96"/></Grid.ColumnDefinitions>
                  <TextBlock Style="{StaticResource Muted}" Text="App"/><TextBlock Grid.Column="1" Style="{StaticResource Muted}" Text="CPU" HorizontalAlignment="Right"/><TextBlock Grid.Column="2" Style="{StaticResource Muted}" Text="RAM" HorizontalAlignment="Right"/><TextBlock Grid.Column="3" Style="{StaticResource Muted}" Text="Graphics card" HorizontalAlignment="Right"/></Grid></Border>
                <ItemsControl x:Name="SlowRows" Focusable="False" ItemTemplate="{StaticResource SlowRow}"/></StackPanel></Border></StackPanel></Border>
            <DockPanel Margin="0,26,0,12"><Button DockPanel.Dock="Right" Style="{StaticResource Quiet}" Tag="files:scan" Content="Check again" VerticalAlignment="Center"/><Button x:Name="FilesFix" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="files:fix" Content="Install what is missing" Visibility="Collapsed" Margin="0,0,6,0"/><StackPanel><TextBlock Style="{StaticResource H2}" Text="Files that games need"/><TextBlock x:Name="FilesNote" Style="{StaticResource Muted}" Text="Checking Visual C++ and DirectX"/></StackPanel></DockPanel>
            <Border Style="{StaticResource List}" Padding="0,4,0,0"><ItemsControl x:Name="FilesRows" Focusable="False" ItemTemplate="{StaticResource FileRow}"><ItemsControl.ItemsPanel><ItemsPanelTemplate><UniformGrid Columns="{DynamicResource nCols}"/></ItemsPanelTemplate></ItemsControl.ItemsPanel></ItemsControl></Border>
            <DockPanel Margin="0,26,0,0"><Button x:Name="GuideOpen" DockPanel.Dock="Right" Tag="guide:open" Content="Open the driver app" Visibility="Collapsed"/><StackPanel><TextBlock Style="{StaticResource H2}" Text="Graphics card guide"/><TextBlock Style="{StaticResource Muted}" Text="What to pick in your card's own app. Nothing is changed from here."/></StackPanel></DockPanel>
            <WrapPanel x:Name="GuideTabs" Margin="0,12,0,6"/>
            <Border Style="{StaticResource List}" Padding="0,0,0,6"><ItemsControl x:Name="GuideRows" Focusable="False" ItemTemplate="{StaticResource GuideRow}"/></Border>
          </StackPanel></ScrollViewer></DockPanel>

        <!-- internet -->
        <DockPanel x:Name="P_net" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,22">
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Internet"/><TextBlock Style="{StaticResource Lead}" Text="See where lag comes from, and pick your DNS."/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,20">
            <DockPanel Margin="0,0,0,12"><Button x:Name="NetBtn" DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="net:test" Content="Test my ping" Margin="18,0,0,0"/>
              <StackPanel VerticalAlignment="Center"><TextBlock Style="{StaticResource H2}" Text="Ping to Europe"/><TextBlock x:Name="NetNote" Style="{StaticResource Muted}" Text="Measures the way to servers in five European cities, the same ones for everyone. Takes about 7 seconds."/></StackPanel></DockPanel>
            <Border x:Name="NetPanel" Style="{StaticResource List}" Visibility="Collapsed"><StackPanel>
              <ItemsControl x:Name="NetPlaces" Focusable="False" ItemTemplate="{StaticResource PlaceRow}" Margin="0,8,0,6"/>
              <TextBlock x:Name="NetFacts" Style="{StaticResource Muted}" Margin="2,0,0,12"/>
              <Border Style="{StaticResource List}"><ItemsControl x:Name="NetRows" Focusable="False" ItemTemplate="{StaticResource CheckRow}"/></Border></StackPanel></Border>
            <DockPanel Margin="0,30,0,12"><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button Style="{StaticResource Quiet}" Tag="dns:flush" Content="Flush DNS" ToolTip="Forgets the addresses Windows remembered. Fixes a site that moved and will not load."/><Button Tag="dns:speed" Content="Test the speed of each" Margin="6,0,0,0"/></StackPanel>
              <StackPanel><TextBlock Style="{StaticResource H2}" Text="DNS"/><TextBlock x:Name="DnsNote" Style="{StaticResource Muted}" Text="Reading your DNS"/></StackPanel></DockPanel>
            <Border Style="{StaticResource List}"><ItemsControl x:Name="DnsRows" Focusable="False" ItemTemplate="{StaticResource ActRow}"/></Border>
            <TextBlock Style="{StaticResource Muted}" Margin="2,12,0,0" MaxWidth="680" HorizontalAlignment="Left" Text="A faster DNS opens websites and launchers a bit sooner. It does not change your ping in a game."/>
          </StackPanel></ScrollViewer></DockPanel>

        <!-- repair -->
        <DockPanel x:Name="P_repair" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Repair"/><TextBlock Style="{StaticResource Lead}" Text="Fixes for common Windows problems. Each one says what it does before it starts."/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16">
            <Border Margin="0,0,0,30"><DockPanel><Button DockPanel.Dock="Right" Style="{StaticResource PrimaryPlain}" Tag="health:ask" Content="Start the scan" Margin="20,0,0,0"/>
              <StackPanel><TextBlock Style="{StaticResource H2}" Text="Windows health scan"/><TextBlock Style="{StaticResource Muted}" MaxWidth="600" HorizontalAlignment="Left" Margin="0,2,0,0" Text="Checks every Windows file with Windows' own tool (sfc /scannow) and replaces damaged ones. DISM only runs when it is needed. Takes 5 to 15 minutes, and you can keep using the PC."/>
                <TextBlock x:Name="HealthLast" Style="{StaticResource Muted}" Margin="0,6,0,0"/></StackPanel></DockPanel></Border>
            <ItemsControl x:Name="RepairGroups" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/></StackPanel></ScrollViewer></DockPanel>

        <!-- windows -->
        <DockPanel x:Name="P_windows" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="Windows"/><TextBlock Style="{StaticResource Lead}" Text="Updates, extra features and the classic settings windows."/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16"><ItemsControl x:Name="UpdGroups" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/><ItemsControl x:Name="FeatGroups" Focusable="False" ItemTemplate="{StaticResource GroupSwitch}"/>
            <TextBlock Style="{StaticResource H2}" Text="Classic settings windows"/><WrapPanel x:Name="PanelBtns" Margin="0,12,-8,0"/></StackPanel></ScrollViewer></DockPanel>

        <!-- about -->
        <DockPanel x:Name="P_about" Visibility="Collapsed">
          <DockPanel DockPanel.Dock="Top" Margin="0,0,12,18">
            <StackPanel VerticalAlignment="Top"><TextBlock Style="{StaticResource H1}" Text="About and settings"/><TextBlock x:Name="AboutVer" Style="{StaticResource Lead}"/></StackPanel></DockPanel>
          <ScrollViewer Style="{StaticResource Page}"><StackPanel Margin="0,0,12,16"><ItemsControl x:Name="AboutGroups" Focusable="False" ItemTemplate="{StaticResource GroupAct}"/></StackPanel></ScrollViewer></DockPanel>
      </Grid>

      <!-- the job that is running -->
      <Border x:Name="JobBar" Grid.Row="2" Visibility="Collapsed" Background="{DynamicResource cPanel}" BorderBrush="{DynamicResource cLine}" BorderThickness="0,1,0,0" Padding="38,13,38,15"><StackPanel>
        <DockPanel><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button x:Name="JobList" Style="{StaticResource Quiet}" Tag="job:list" Content="Open as a text file" Visibility="Collapsed"/><Button x:Name="JobMore" Style="{StaticResource Quiet}" Tag="job:more" Content="Show details"/><Button x:Name="JobStop" Tag="job:stop" Content="Stop" Margin="6,0,0,0"/></StackPanel>
          <StackPanel VerticalAlignment="Center" Margin="0,0,20,0"><DockPanel><TextBlock x:Name="JobPct" DockPanel.Dock="Right" FontWeight="SemiBold"/><TextBlock x:Name="JobText" FontWeight="SemiBold" TextWrapping="NoWrap" TextTrimming="CharacterEllipsis"/></DockPanel><ProgressBar x:Name="JobProg" Maximum="100" Margin="0,8,0,0"/></StackPanel></DockPanel>
        <ListBox x:Name="JobLog" Visibility="Collapsed" Height="150" Margin="0,12,0,0" SelectionMode="Extended" FontFamily="Cascadia Mono, Consolas" FontSize="13" Foreground="{DynamicResource cText}" Background="{DynamicResource cBg}" BorderBrush="{DynamicResource cLine}" AutomationProperties.Name="Details" ScrollViewer.HorizontalScrollBarVisibility="Disabled" VirtualizingPanel.IsVirtualizing="True" VirtualizingPanel.VirtualizationMode="Recycling" VirtualizingPanel.ScrollUnit="Item">
          <ListBox.Template><ControlTemplate TargetType="ListBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="10"><ScrollViewer x:Name="Scroll" Focusable="False" CanContentScroll="True" Padding="10,8"><ItemsPresenter/></ScrollViewer></Border></ControlTemplate></ListBox.Template>
          <ListBox.ItemTemplate><DataTemplate><TextBlock Text="{Binding Mode=OneTime}" TextWrapping="Wrap" LineHeight="19"/></DataTemplate></ListBox.ItemTemplate>
          <ListBox.ItemContainerStyle><Style TargetType="ListBoxItem"><Setter Property="FocusVisualStyle" Value="{x:Null}"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><Border x:Name="B" Background="Transparent" Padding="4,0"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsSelected" Value="True"><Setter TargetName="B" Property="Background" Value="{DynamicResource cHover}"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style></ListBox.ItemContainerStyle></ListBox></StackPanel></Border>

      <!-- short message -->
      <Border x:Name="Toast" Grid.Row="1" Visibility="Collapsed" HorizontalAlignment="Center" VerticalAlignment="Bottom" Margin="36,0,36,100" Cursor="Hand" ToolTip="Click to hide" Padding="18,12" CornerRadius="8" Background="{DynamicResource cText}" MaxWidth="640"><TextBlock x:Name="ToastText" Foreground="{DynamicResource cBg}"/></Border>
    </Grid>

    <!-- question -->
    <Grid x:Name="Ask" Grid.ColumnSpan="2" Visibility="Collapsed" Background="{DynamicResource cShade}" Panel.ZIndex="20" FocusManager.IsFocusScope="True" KeyboardNavigation.TabNavigation="Cycle" KeyboardNavigation.DirectionalNavigation="Contained" KeyboardNavigation.ControlTabNavigation="Cycle">
      <Border x:Name="AskBox" Focusable="True" KeyboardNavigation.IsTabStop="False" FocusVisualStyle="{x:Null}" Style="{StaticResource Panel}" CornerRadius="12" MaxWidth="620" MinWidth="440" MaxHeight="620" HorizontalAlignment="Center" VerticalAlignment="Center" Padding="30,26" Margin="30,50"><DockPanel>
        <TextBlock x:Name="AskTitle" DockPanel.Dock="Top" Style="{StaticResource H1}" FontSize="20"/>
        <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,22,0,0"><Button x:Name="AskNo" Tag="ask:no" Content="Cancel" Padding="18,10"/><Button x:Name="AskAlt" Tag="ask:alt" Margin="8,0,0,0" Padding="18,10" Visibility="Collapsed"/><Button x:Name="AskYes" Style="{StaticResource PrimaryPlain}" Tag="ask:yes" Margin="8,0,0,0"/></StackPanel>
        <CheckBox x:Name="AskOpt" DockPanel.Dock="Bottom" Margin="0,16,0,0" Visibility="Collapsed"/>
        <ScrollViewer x:Name="AskScroll" Style="{StaticResource Page}" Focusable="True" Margin="0,8,-14,0"><StackPanel Margin="0,0,14,0"><TextBlock x:Name="AskText" LineHeight="22" Foreground="{DynamicResource cMuted}"/>
          <Border x:Name="AskPanel" Margin="0,16,0,0" Style="{StaticResource List}" Visibility="Collapsed"><ItemsControl x:Name="AskRows" Focusable="False" ItemTemplate="{StaticResource CheckRow}"/></Border></StackPanel></ScrollViewer></DockPanel></Border>
      <Button Style="{StaticResource Cap}" Tag="win:close" Content="&#xE8BB;" HorizontalAlignment="Right" VerticalAlignment="Top" AutomationProperties.Name="Close"/></Grid>
  </Grid>
</Window>
'@
