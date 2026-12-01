package gameObjects
{
   import engine.Lib;
   import engine.MButton;
   import engine.MDisplayObjectContainer;
   import engine.MMovieClip;
   import engine.MSprite;
   import engine.MStage;
   import engine.sound.Sounder;
   import engine.system.call;
   import engine.system.getObjectByName;
   import engine.system.stepTo;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.Hangar;
   
   public class ShipWave extends MDisplayObjectContainer
   {
      
      public var effectName:String;
      
      public var isHider:Boolean;
      
      public var delay:int;
      
      public var isShower:Boolean;
      
      public var callForModule:String;
      
      public var callOnEnd:String;
      
      public var sound:int = 0;
      
      private var phase:Number;
      
      private var a:Array = [];
      
      public function ShipWave()
      {
         super();
      }
      
      public static function spawnWave(param1:String) : void
      {
         var _loc2_:Module = null;
         if(MButton.clickedButton)
         {
            _loc2_ = MButton.clickedButton.parent as Module;
            if(_loc2_)
            {
               Module.buttonPressed();
            }
            else
            {
               _loc2_ = GameplayScene.ship.cabin;
            }
         }
         else if(MStage.currentScene is GameplayScene)
         {
            _loc2_ = GameplayScene.ship.cabin;
         }
         else
         {
            _loc2_ = Hangar.currentHangar.ship.cabin;
         }
         _loc2_.addChild(Lib.loadObject(param1));
      }
      
      public static function healModule(param1:Module) : void
      {
         param1.currentHP = Math.min(param1.HP,param1.currentHP + param1.HP / 2);
         param1.refreshBar();
      }
      
      override public function constructor() : void
      {
         var _loc1_:Array = null;
         phase = 0;
         a.length = 0;
         if(isShower)
         {
            _loc1_ = Hangar.currentHangar.getShipModules();
         }
         else
         {
            _loc1_ = GameplayScene.ship.modules.childrens;
         }
         for each(var _loc2_:Module in _loc1_)
         {
            if(_loc2_.HP > 0)
            {
               a.push(_loc2_);
            }
         }
      }
      
      override public function update() : void
      {
         var _loc5_:int = 0;
         var _loc6_:Module = null;
         var _loc2_:Number = NaN;
         var _loc3_:Number = NaN;
         var _loc4_:MMovieClip = null;
         if(delay > 0)
         {
            delay = delay - 1;
            return;
         }
         if(sound > 0)
         {
            if(phase < 2)
            {
               Sounder.snd(sound);
            }
         }
         phase += 5;
         var _loc1_:Number = phase * phase;
         _loc5_ = a.length - 1;
         while(_loc5_ >= 0)
         {
            _loc6_ = a[_loc5_];
            _loc2_ = _loc6_.x_Global - parent.x_Global;
            _loc3_ = _loc6_.y_Global - parent.y_Global;
            if(_loc2_ * _loc2_ + _loc3_ * _loc3_ <= _loc1_)
            {
               if(_loc6_.currentHP > 0)
               {
                  _loc4_ = Lib.loadObject(effectName) as MMovieClip;
                  _loc4_.x = _loc6_.x;
                  _loc4_.y = _loc6_.y;
                  _loc4_.r = int(Math.random() * 4) * 3.141592653589793 / 2;
                  if(MStage.currentScene is Hangar)
                  {
                     Hangar.currentHangar.addChild(_loc4_);
                  }
                  else
                  {
                     GameplayScene.ship.guns.addChild(_loc4_);
                  }
                  if(callForModule)
                  {
                     (getObjectByName(callForModule,this) as Function)(_loc6_);
                  }
               }
               a.splice(_loc5_,1);
            }
            _loc5_--;
         }
         if(isHider)
         {
            hideItemsInList(GameplayScene.ship.modules.childrens,phase);
            hideItemsInList(GameplayScene.ship.links.childrens,phase);
            hideItemsInList(GameplayScene.ship.guns.childrens,phase);
         }
         else if(isShower)
         {
            showItemsInList(Hangar.currentHangar.getShipModules(),phase);
            showItemsInList(Hangar.currentHangar.ship.links.childrens,phase);
            if(phase > 600)
            {
               if(callOnEnd)
               {
                  call(callOnEnd,this);
               }
               remove();
            }
         }
         else if(a.length < 1)
         {
            if(callOnEnd)
            {
               call(callOnEnd,this);
            }
            remove();
         }
      }
      
      private function hideItemsInList(param1:Array, param2:Number) : void
      {
         var _loc4_:Number = NaN;
         var _loc5_:Number = NaN;
         var _loc3_:Number = param2 * param2;
         for each(var _loc6_:MSprite in param1)
         {
            if(!(_loc6_ is MMovieClip))
            {
               _loc4_ = x_Global - _loc6_.x_Global;
               _loc5_ = y_Global - _loc6_.y_Global;
               if(_loc4_ * _loc4_ + _loc5_ * _loc5_ <= _loc3_)
               {
                  _loc6_.alpha -= 0.05;
               }
            }
         }
      }
      
      private function showItemsInList(param1:Array, param2:Number) : void
      {
         var _loc4_:Number = NaN;
         var _loc5_:Number = NaN;
         var _loc3_:Number = param2 * param2;
         for each(var _loc6_:MSprite in param1)
         {
            _loc4_ = x_Global - _loc6_.x_Global;
            _loc5_ = y_Global - _loc6_.y_Global;
            if(_loc4_ * _loc4_ + _loc5_ * _loc5_ <= _loc3_)
            {
               _loc6_.alpha = stepTo(_loc6_.alpha,1,0.1);
            }
         }
      }
   }
}

