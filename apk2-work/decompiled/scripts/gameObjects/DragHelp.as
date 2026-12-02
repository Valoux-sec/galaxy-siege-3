package gameObjects
{
   import engine.MDisplayObject;
   import engine.MSprite;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.SceneBase;
   
   public class DragHelp extends MSprite
   {
      
      private var phase:int;
      
      public function DragHelp()
      {
         super();
      }
      
      override public function constructor() : void
      {
         phase = 0;
      }
      
      override public function update() : void
      {
         if(!Module.dragTime || SceneBase.playerShip && SceneBase.playerShip.allModules.length >= 6 || GameplayScene.currentLevel > 1 || SceneBase.currentScene.storage.childrens.length == 0)
         {
            visible = false;
            return;
         }
         visible = true;
         phase = phase + 1;
         if(phase > 180)
         {
            phase = 0;
         }
         if(phase > 90)
         {
            xSpeed += (getFreeShipX() - x) / 40;
            ySpeed += (getFreeShipY() - y) / 40;
         }
         else
         {
            xSpeed += ((SceneBase.currentScene.storage.childrens[0] as MDisplayObject).x_Global - x) / 40;
            ySpeed += ((SceneBase.currentScene.storage.childrens[0] as MDisplayObject).y_Global - y) / 40;
         }
         if(phase == 70)
         {
            frame = 1;
         }
         if(phase == 160)
         {
            frame = 0;
         }
         xSpeed *= 0.8;
         ySpeed *= 0.8;
      }
      
      private function getFreeShipX() : Number
      {
         var _loc1_:int = 0;
         var _loc2_:int = 0;
         _loc1_ = 400;
         while(_loc1_ < 655)
         {
            _loc2_ = 140;
            while(_loc2_ < 350)
            {
               if(SceneBase.currentScene.cellAt(_loc1_,_loc2_) == 2 && SceneBase.playerShip.modules[SceneBase.playerShip.g2lY(_loc2_)][SceneBase.playerShip.g2lX(_loc1_)] == null)
               {
                  return _loc1_;
               }
               _loc2_ += 50;
            }
            _loc1_ += 100;
         }
         return 350;
      }
      
      private function getFreeShipY() : Number
      {
         var _loc1_:int = 0;
         var _loc2_:int = 0;
         _loc1_ = 400;
         while(_loc1_ < 655)
         {
            _loc2_ = 140;
            while(_loc2_ < 350)
            {
               if(SceneBase.currentScene.cellAt(_loc1_,_loc2_) == 2 && !SceneBase.playerShip.modules[SceneBase.playerShip.g2lY(_loc2_)][SceneBase.playerShip.g2lX(_loc1_)])
               {
                  return _loc2_;
               }
               _loc2_ += 50;
            }
            _loc1_ += 100;
         }
         return 290;
      }
   }
}

