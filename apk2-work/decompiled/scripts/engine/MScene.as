package engine
{
   import engine.sound.Music;
   import engine.system.randItem;
   import engine.system.randItemRemove;
   
   public class MScene extends MDisplayObjectContainer
   {
      
      public var isScrollable:Boolean = false;
      
      public var bgR:Number = 0;
      
      public var bgG:Number = 0;
      
      public var bgB:Number = 0;
      
      public var isStatic:Boolean;
      
      public var isNoStackable:Boolean;
      
      public var faderType:String;
      
      public var music_intro:int = 0;
      
      public var music_loop:int = 0;
      
      private var mvol:Number = 1;
      
      public var nameInLib:String;
      
      public var fps:MTextField;
      
      public var musicButton:MButton;
      
      public var fxButton:MButton;
      
      public var keepAvake:Boolean = false;
      
      public function MScene()
      {
         super();
      }
      
      private static function holders() : void
      {
         randItemRemove(null);
         randItem(null);
      }
      
      public function get music_volume() : Number
      {
         return mvol;
      }
      
      public function set music_volume(param1:Number) : void
      {
         if(mvol != param1)
         {
            mvol = param1;
            Music.setSceneMusVol(param1);
         }
      }
      
      override public function constructor() : void
      {
         fxButton = this.getChildrenByNameRecursive("fxButton") as MButton;
         musicButton = this.getChildrenByNameRecursive("musicButton") as MButton;
         x = 0;
         y = 0;
         r = 0;
         alpha = 1;
         scale = 1;
         scaleX = 1;
         scaleY = 1;
         midX = 0;
         midY = 0;
         visible = true;
      }
      
      final override internal function updateInner() : void
      {
         update();
         updateChildsAndGlobalVars();
      }
      
      public function onShow() : void
      {
      }
      
      public function onHide() : void
      {
      }
      
      public function onMouseDown(param1:Number, param2:Number) : void
      {
      }
      
      public function onMouseUp(param1:Number, param2:Number) : void
      {
      }
      
      public function onMouseMove(param1:Number, param2:Number) : void
      {
      }
      
      public function onKeyDown(param1:int) : void
      {
      }
   }
}

