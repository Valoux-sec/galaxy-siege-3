package gameObjects
{
   import engine.Lib;
   import engine.MMovieClip;
   import engine.sound.Sounder;
   import gameObjects.scenes.GameplayScene;
   
   public class PlasmaGun extends Gun
   {
      
      public function PlasmaGun()
      {
         super();
      }
      
      override public function shot() : void
      {
         Sounder.snd(sndNum);
         sndNum = sndNum + 1;
         if(sndNum > 28)
         {
            sndNum = 26;
         }
         if(gunW > 0)
         {
            sx = x_Global + g.cos_Global * gunLen + g.sin_Global * gunPhase;
            sy = y_Global + g.sin_Global * gunLen + g.cos_Global * gunPhase;
            gunPhase = -gunPhase;
         }
         else
         {
            sx = x_Global + g.cos_Global * gunLen;
            sy = y_Global + g.sin_Global * gunLen;
         }
         GameplayScene.shootPlasma(sx,sy,target,damage);
         var _loc1_:MMovieClip = Lib.loadObject("plasmaFire");
         _loc1_.r = Math.random() * 6.283185307179586;
         _loc1_.x = sx;
         _loc1_.y = sy;
         _loc1_.r = g.r_Global;
         GameplayScene.bullets.addChild(_loc1_);
         gSpeed *= 0.25;
      }
   }
}

