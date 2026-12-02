package engine.triggers
{
   import engine.MDisplayObject;
   import engine.system.call;
   
   public class TriggerIfMobile extends MDisplayObject
   {
      
      public var onMobile:String;
      
      public var onNotMobile:String;
      
      private var trigged:Boolean = false;
      
      public function TriggerIfMobile()
      {
         super();
      }
      
      override public function constructor() : void
      {
         trigged = false;
      }
      
      override public function update() : void
      {
         if(!trigged)
         {
            trigged = true;
            if(onMobile)
            {
               call(onMobile,this);
            }
            return;
         }
      }
   }
}

