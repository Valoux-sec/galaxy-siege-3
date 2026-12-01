package gameObjects
{
   import engine.Lib;
   import engine.MMovieClip;
   import engine.MSprite;
   import engine.sound.Sounder;
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   
   public class AlienBeamer extends MSprite
   {
      
      private static var delay:int;
      
      private static var p:Point = new Point();
      
      private var prevX:Number;
      
      private var prevY:Number;
      
      public var damage:int;
      
      public function AlienBeamer()
      {
         super();
      }
      
      override public function constructor() : void
      {
         super.constructor();
         damage += GameplayScene.getCurrentLevelNum() / 3;
         visible = false;
         delay = 0;
         x_Global = 0;
         y_Global = 0;
         prevX = x_Global;
         prevY = y_Global;
      }
      
      override public function update() : void
      {
         var _loc1_:MMovieClip = null;
         delay = delay - 1;
         var _loc3_:GameplayScene;
         if(delay <= 0 && ((_loc3_ = GameplayScene,!gameObjects.scenes.GameplayScene._gameIsEnded)))
         {
            p.x = x_Global - prevX;
            p.y = y_Global - prevY;
            if(p.x * p.x + p.y * p.y > 50)
            {
               for each(var _loc2_:Unit in Unit.friends)
               {
                  if(_loc2_.HP > 0 && _loc2_.tint == 0)
                  {
                     if((_loc2_.x_Global - x_Global) * (_loc2_.x_Global - x_Global) + (_loc2_.y_Global - y_Global) * (_loc2_.y_Global - y_Global) <= 900)
                     {
                        p.normalize(8);
                        _loc2_.damageIt(damage,p.x,p.y);
                        Sounder.snd(29 + Math.random() * 2.999999,Math.min(1,0.3 + damage / 7));
                        _loc2_.rSpeed = -0.1;
                        _loc1_ = Lib.loadObject("beamM") as MMovieClip;
                        _loc1_.x = (x_Global + _loc2_.x_Global) / 2;
                        _loc1_.y = (y_Global + _loc2_.y_Global) / 2;
                        _loc1_.r = Math.atan2(p.x,p.y);
                        _loc1_.scale = Math.min(2,0.3 + damage / 10);
                        GameplayScene.addToBulletsLayer(_loc1_);
                        delay = Math.min(4,20 - GameplayScene.getCurrentLevelNum());
                        break;
                     }
                  }
               }
            }
         }
         prevX = x_Global;
         prevY = y_Global;
      }
   }
}

