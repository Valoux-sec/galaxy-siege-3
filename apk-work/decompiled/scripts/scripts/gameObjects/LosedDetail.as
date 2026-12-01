package gameObjects
{
   import engine.Lib;
   import engine.MSprite;
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   
   public class LosedDetail extends MSprite
   {
      
      private static var p:Point = new Point();
      
      public function LosedDetail()
      {
         super();
      }
      
      public static function makeLosedAllChildrens(param1:MSprite) : void
      {
         var _loc3_:int = 0;
         var _loc4_:MSprite = null;
         var _loc2_:LosedDetail = null;
         _loc3_ = param1.childrens.length - 1;
         while(_loc3_ >= 0)
         {
            _loc4_ = param1.childrens[_loc3_];
            if(_loc4_)
            {
               if(_loc4_.animation != 124)
               {
                  _loc2_ = Lib.loadObject("gameObjects.LosedDetail");
                  _loc2_.copyIt(_loc4_);
                  _loc4_.remove();
               }
            }
            _loc3_--;
         }
      }
      
      public static function makeLosedIt(param1:MSprite) : void
      {
         var _loc2_:LosedDetail = Lib.loadObject("gameObjects.LosedDetail");
         _loc2_.copyIt(param1);
      }
      
      private function copyIt(param1:MSprite) : void
      {
         animation = param1.animation;
         frame = param1.frame;
         x = param1.x_Global - GameplayScene.mainLayer.x;
         y = param1.y_Global - GameplayScene.mainLayer.y;
         r = param1.r_Global;
         scale = param1.scale;
         rSpeed = Math.random() * 0.3 - 0.15;
         p.x = param1.x_Global - param1.parent.x_Global + Math.random() - 0.5;
         p.y = param1.y_Global - param1.parent.y_Global + Math.random() - 0.5;
         p.normalize(2);
         xSpeed = p.x + Math.random() - 0.5;
         ySpeed = p.y + Math.random() - 0.5;
         GameplayScene.mainLayer.addChild(this);
      }
      
      override public function update() : void
      {
         xSpeed *= 0.98;
         ySpeed *= 0.98;
         rSpeed *= 0.99;
         if(y_Global >= 500)
         {
            remove();
         }
      }
   }
}

