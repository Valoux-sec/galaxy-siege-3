package engine.triggers
{
   import engine.MDisplayObject;
   import engine.system.call;
   
   public class TriggerTime extends MDisplayObject
   {
      
      public var callIt:String;
      
      public var repeats:int = 1;
      
      public var delay:int;
      
      private var delayCounter:int;
      
      public function TriggerTime()
      {
         super();
      }
      
      override public function constructor() : void
      {
         delayCounter = delay;
      }
      
      override public function update() : void
      {
         baseUpdate();
      }
      
      public function baseUpdate() : void
      {
         if(repeats != 0)
         {
            delayCounter = delayCounter - 1;
            if(delayCounter < 0)
            {
               delayCounter = delay;
               repeats = repeats - 1;
               call(callIt,this);
            }
         }
      }
   }
}

