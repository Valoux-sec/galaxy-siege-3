package gameObjects
{
   import engine.Lib;
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MStage;
   import engine.sound.Sounder;
   import gameObjects.scenes.SceneBase;
   
   public class ElectroWave extends MDisplayObject
   {
      
      private var ar:Array = [];
      
      private var rad:int;
      
      public var type:int;
      
      public var delay:int;
      
      private var callback:Function;
      
      public function ElectroWave()
      {
         super();
         visible = false;
      }
      
      public static function aply(param1:int, param2:int, param3:Function = null) : ElectroWave
      {
         var _loc4_:ElectroWave = Lib.loadObject("gameObjects.ElectroWave") as ElectroWave;
         _loc4_.x = SceneBase.playerShip.cabin.x;
         _loc4_.y = SceneBase.playerShip.cabin.y;
         _loc4_.type = param1;
         _loc4_.delay = param2;
         _loc4_.callback = param3;
         MStage.currentScene.addChild(_loc4_);
         _loc4_.init();
         return _loc4_;
      }
      
      override public function constructor() : void
      {
         ar.length = 0;
         rad = 4;
         delay = 0;
      }
      
      public function init() : void
      {
         for each(var _loc1_:MDisplayObjectContainer in SceneBase.playerShip.childrens)
         {
            Effect.applyFirst(_loc1_,type);
         }
      }
      
      override public function update() : void
      {
         var _loc2_:Number = NaN;
         var _loc3_:Effect = null;
         delay = delay - 1;
         if(delay > 0)
         {
            return;
         }
         if(delay == -1)
         {
            if(type < 2)
            {
               Sounder.snd(58);
            }
         }
         if(!MStage.currentFader)
         {
            rad += 5;
         }
         if(rad > 700)
         {
            if(callback != null)
            {
               callback();
            }
            remove();
            return;
         }
         var _loc1_:int = rad * rad;
         for each(var _loc4_:MDisplayObjectContainer in SceneBase.playerShip.childrens)
         {
            _loc2_ = (_loc4_.x - x) * (_loc4_.x - x) + (_loc4_.y - y) * (_loc4_.y - y);
            if(_loc2_ < _loc1_)
            {
               if(ar.indexOf(_loc4_) < 0)
               {
                  ar.push(_loc4_);
                  _loc3_ = Lib.loadObject("electric") as Effect;
                  _loc3_.x = 0;
                  _loc3_.y = 0;
                  _loc3_.type = type;
                  _loc4_.addChildAt(_loc3_,0);
                  if(!(_loc4_ is Module))
                  {
                     _loc3_.animation = 0;
                  }
                  _loc4_.recalcGlobals();
                  _loc3_.recalcGlobals();
               }
            }
         }
      }
   }
}

