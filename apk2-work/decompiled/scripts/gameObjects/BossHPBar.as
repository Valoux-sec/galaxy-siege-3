package gameObjects
{
   import engine.MSlice9;
   import engine.MSprite;
   import engine.system.stepTo;
   import gameObjects.scenes.GameplayScene;
   
   public class BossHPBar extends MSlice9
   {
      
      public var bar:MSprite;
      
      private var fullHP:Number;
      
      private var currentbossHP:int;
      
      public function BossHPBar()
      {
         super();
      }
      
      override public function constructor() : void
      {
         if(GameplayScene.bossInstance)
         {
            currentbossHP = GameplayScene.bossInstance.currentHP;
            fullHP = currentbossHP;
            scaleX = (currentbossHP + 16) / 128;
            update();
            bar.tint = 0;
            y = -20;
         }
      }
      
      override public function update() : void
      {
         if(currentbossHP > GameplayScene.bossInstance.currentHP)
         {
            currentbossHP = GameplayScene.bossInstance.currentHP;
            bar.tint = 0.8;
         }
         if(bar.tint > 0)
         {
            bar.tint = stepTo(bar.tint,0,0.1);
         }
         if(currentbossHP <= 1)
         {
            y = stepTo(y,-20,0.5);
         }
         else
         {
            y = stepTo(y,20,0.5);
         }
         bar.scaleX = currentbossHP / 8;
         bar.x = -scaleX * 32 + 4 + bar.scaleX * 2;
         bar.frame = currentbossHP / fullHP * 4;
      }
   }
}

