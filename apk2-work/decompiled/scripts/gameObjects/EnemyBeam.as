package gameObjects
{
   public class EnemyBeam extends Enemy
   {
      
      public function EnemyBeam()
      {
         super();
      }
      
      override public function attackProcess() : void
      {
         if(midX > 0)
         {
            midX -= 4;
         }
         if(dist(target) < boundingR + target.boundingR)
         {
            if(delay < 0)
            {
               Shield.damageX = x_Global;
               Shield.damageY = y_Global;
               target.onDamage(damage);
               frame = 1;
               midX = 16;
               delay = firerate;
               r = Math.atan2(target.y_Global - y_Global,target.x_Global - x_Global);
            }
            xSpeed *= 0.8;
            ySpeed *= 0.8;
         }
         else
         {
            courseX += (target.x_Global - x) / 120;
            courseY += (target.y_Global - y) / 120;
            courseX *= 0.84;
            courseY *= 0.84;
            r = Math.atan2(ySpeed,xSpeed);
         }
      }
   }
}

