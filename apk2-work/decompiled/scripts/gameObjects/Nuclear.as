package gameObjects
{
   import engine.Lib;
   import engine.MButton;
   import engine.MMovieClip;
   import engine.sound.Sounder;
   import gameObjects.scenes.GameplayScene;
   
   public class Nuclear extends Module
   {
      
      public var btn:MButton;
      
      public function Nuclear()
      {
         super();
      }
      
      override public function landing() : void
      {
         if(dragTime)
         {
            if(btn)
            {
               btn.enabled = false;
            }
         }
         super.landing();
      }
      
      override public function onDie() : void
      {
         if(btn)
         {
            btn.remove();
         }
         super.onDie();
      }
      
      override public function onDisable() : void
      {
         super.onDisable();
         btnDisable();
      }
      
      private function btnDisable() : void
      {
         if(btn)
         {
            btn.remove();
         }
      }
      
      public function onRepairClick() : void
      {
         btnDisable();
         var _loc1_:ElectroWave = ElectroWave.aply(2,0);
         _loc1_.x = x;
         _loc1_.y = y;
         Sounder.snd(29);
      }
      
      public function onDutyClick() : void
      {
         btnDisable();
         GameplayScene.instance.addDuty("rocketDuty",-100,-60);
         GameplayScene.instance.addDuty("rocketDuty",-500,-170);
         GameplayScene.instance.addDuty("rocketDuty",850,60);
         GameplayScene.instance.addDuty("rocketDuty",1250,170);
      }
      
      public function onNuclearClick() : void
      {
         var _loc3_:Number = NaN;
         var _loc1_:Number = NaN;
         Sounder.snd(37);
         GameplayScene.tryas(70);
         var _loc4_:MMovieClip = Lib.loadObject("nuclearExp") as MMovieClip;
         _loc4_.x = x_Global;
         _loc4_.y = y_Global;
         GameplayScene.instance.addChild(_loc4_);
         var _loc2_:Array = [].concat(GameplayScene.allEnemies);
         for each(var _loc5_:Unit in _loc2_)
         {
            _loc5_.onDamage(damage);
            _loc3_ = Math.atan2(_loc5_.y_Global - y_Global,_loc5_.x_Global - x_Global);
            _loc1_ = Math.sqrt(_loc5_.dist(this));
            _loc5_.xSpeed = Math.cos(_loc3_) * 30000 / _loc1_ / _loc5_.bounding;
            _loc5_.ySpeed = Math.sin(_loc3_) * 30000 / _loc1_ / _loc5_.bounding;
         }
         btnDisable();
      }
   }
}

